/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.jobs.ibmi.userspace;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.ByteBuffer;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.Properties;

import com.ibm.as400.access.CharConverter;

import de.tools400.rpgunit.core.model.ibmi.I5Library;
import de.tools400.rpgunit.core.model.ibmi.I5ServiceProgram;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;

/**
 * A result user space saved in a file (SPEC.md of issue 25, section 8):
 * <code>&lt;name&gt;.bin</code> holds the used part of the user space,
 * <code>&lt;name&gt;.properties</code> next to it the CCSID of the job, that
 * wrote it (key <code>ccsid</code>), optionally the library of the test suite
 * (key <code>library</code>) and informational keys.
 * <p>
 * The files are written by the library for the tests of the plug-in and by the
 * plug-in itself, when the system property {@value #DUMP_USER_SPACE_DIR} names
 * a folder. They are read by the hidden test mode of the result view, that is
 * switched on with the system property {@value #FAKE_USER_SPACE_DIR}, so that
 * the view can be checked without an IBM i.
 */
public final class UserSpaceFile {

    /**
     * System property with the folder of the files of the test mode.
     */
    public static final String FAKE_USER_SPACE_DIR = "de.tools400.rpgunit.fakeUserSpaceDir"; //$NON-NLS-1$

    /**
     * System property with the folder, into which the plug-in saves the result
     * user space of each test run, before it parses it.
     */
    public static final String DUMP_USER_SPACE_DIR = "de.tools400.rpgunit.dumpUserSpaceDir"; //$NON-NLS-1$

    /**
     * Name of the connection of the results loaded from a file.
     */
    public static final String CONNECTION_NAME = "FAKE"; //$NON-NLS-1$

    private static final String EXTENSION_BIN = ".bin"; //$NON-NLS-1$
    private static final String EXTENSION_PROPERTIES = ".properties"; //$NON-NLS-1$
    private static final String KEY_CCSID = "ccsid"; //$NON-NLS-1$
    private static final String KEY_LIBRARY = "library"; //$NON-NLS-1$
    private static final String DEFAULT_LIBRARY = "FAKE"; //$NON-NLS-1$
    private static final String PROPERTIES_COMMENT = "iRPGUnit result user space"; //$NON-NLS-1$

    private final String name;
    private final byte[] bytes;
    private final int ccsid;
    private final String library;

    private UserSpaceFile(String aName, byte[] aBytes, int aCcsid, String aLibrary) {
        name = aName;
        bytes = aBytes;
        ccsid = aCcsid;
        library = aLibrary;
    }

    /**
     * Returns the folder of the test mode.
     *
     * @return folder named by the system property {@value #FAKE_USER_SPACE_DIR}
     *         or <code>null</code>, if the property is not set
     */
    public static File getFakeUserSpaceDir() {
        String tFolder = System.getProperty(FAKE_USER_SPACE_DIR);
        if (tFolder == null || tFolder.trim().length() == 0) {
            return null;
        }
        return new File(tFolder.trim());
    }

    /**
     * Returns whether the test mode is switched on.
     *
     * @return <code>true</code>, if the system property
     *         {@value #FAKE_USER_SPACE_DIR} is set
     */
    public static boolean isFakeMode() {
        return getFakeUserSpaceDir() != null;
    }

    /**
     * Returns the folder, into which the plug-in saves the result user spaces.
     *
     * @return folder named by the system property {@value #DUMP_USER_SPACE_DIR}
     *         or <code>null</code>, if the property is not set
     */
    public static File getDumpUserSpaceDir() {
        String tFolder = System.getProperty(DUMP_USER_SPACE_DIR);
        if (tFolder == null || tFolder.trim().length() == 0) {
            return null;
        }
        return new File(tFolder.trim());
    }

    /**
     * Returns a user space, that can be written to a folder.
     *
     * @param aName name of the files without extension, as a rule the name of
     *        the test suite
     * @param aBytes used part of the user space
     * @param aCcsid CCSID of the text fields of the user space
     * @param aLibrary library of the test suite or <code>null</code>
     * @return the user space
     */
    public static UserSpaceFile of(String aName, byte[] aBytes, int aCcsid, String aLibrary) {
        return new UserSpaceFile(aName, aBytes.clone(), aCcsid, aLibrary);
    }

    /**
     * Returns the names of the files of a folder, without the extension
     * <code>.bin</code>, sorted.
     *
     * @param aFolder folder with the files
     * @return names of the files, empty if the folder does not exist
     */
    public static String[] listNames(File aFolder) {
        List<String> tNames = new ArrayList<>();
        File[] tFiles = aFolder.listFiles();
        if (tFiles != null) {
            for (File tFile : tFiles) {
                String tFileName = tFile.getName();
                if (tFile.isFile() && tFileName.endsWith(EXTENSION_BIN)) {
                    tNames.add(tFileName.substring(0, tFileName.length() - EXTENSION_BIN.length()));
                }
            }
        }
        String[] tSortedNames = tNames.toArray(new String[tNames.size()]);
        Arrays.sort(tSortedNames);
        return tSortedNames;
    }

    /**
     * Returns the name of the file of a test suite. The name of the service
     * program is in upper case, but the file name need not be, e.g.
     * <code>TESTPGM28_v7</code>.
     * 
     * @param aFolder folder with the files
     * @param aServiceProgramName name of the service program
     * @return name of the file without extension
     * @throws IOException if the folder has no such file
     */
    public static String findName(File aFolder, String aServiceProgramName) throws IOException {
        for (String tName : listNames(aFolder)) {
            if (tName.equalsIgnoreCase(aServiceProgramName)) {
                return tName;
            }
        }
        throw new IOException("No file " + aServiceProgramName + EXTENSION_BIN + " in folder " + aFolder.getPath()); //$NON-NLS-1$ //$NON-NLS-2$
    }

    /**
     * Reads <code>&lt;aName&gt;.bin</code> and
     * <code>&lt;aName&gt;.properties</code> of a folder.
     *
     * @param aFolder folder with the files
     * @param aName name of the files without extension, e.g.
     *        <code>TESTPGM28_v7</code>
     * @return the user space
     * @throws IOException if a file cannot be read, the CCSID is missing or the
     *         file is shorter than the length in its header
     */
    public static UserSpaceFile read(File aFolder, String aName) throws IOException {

        File tBinFile = new File(aFolder, aName + EXTENSION_BIN);
        byte[] tBytes = Files.readAllBytes(tBinFile.toPath());
        if (tBytes.length < 4) {
            throw new IOException("File too short: " + tBinFile); //$NON-NLS-1$
        }

        int tLength = ByteBuffer.wrap(tBytes, 0, 4).getInt();
        if (tLength < 4 || tLength > tBytes.length) {
            throw new IOException("Length " + tLength + " of the header does not fit the size " + tBytes.length + " of file " + tBinFile); //$NON-NLS-1$ //$NON-NLS-2$ //$NON-NLS-3$
        }

        File tPropertiesFile = new File(aFolder, aName + EXTENSION_PROPERTIES);
        Properties tProperties = new Properties();
        try (InputStream tStream = new FileInputStream(tPropertiesFile)) {
            tProperties.load(tStream);
        }

        String tCcsid = tProperties.getProperty(KEY_CCSID);
        if (tCcsid == null) {
            throw new IOException("Key '" + KEY_CCSID + "' missing in file " + tPropertiesFile); //$NON-NLS-1$ //$NON-NLS-2$
        }

        int tCcsidNumber;
        try {
            tCcsidNumber = Integer.parseInt(tCcsid.trim());
        } catch (NumberFormatException e) {
            throw new IOException("Invalid CCSID '" + tCcsid + "' in file " + tPropertiesFile, e); //$NON-NLS-1$ //$NON-NLS-2$
        }

        String tLibrary = tProperties.getProperty(KEY_LIBRARY, DEFAULT_LIBRARY).trim();

        return new UserSpaceFile(aName, Arrays.copyOf(tBytes, tLength), tCcsidNumber, tLibrary);
    }

    /**
     * Writes <code>&lt;name&gt;.bin</code> and
     * <code>&lt;name&gt;.properties</code> into a folder, the counterpart of
     * {@link #read(File, String)}. Existing files are replaced, a missing
     * folder is created.
     *
     * @param aFolder folder of the files
     * @param anInformation informational keys of the <code>.properties</code>;
     *        the keys <code>ccsid</code> and <code>library</code> are taken
     *        from this user space instead
     * @throws IOException if the folder cannot be created or a file cannot be
     *         written
     */
    public void write(File aFolder, Map<String, String> anInformation) throws IOException {

        Files.createDirectories(aFolder.toPath());

        Files.write(new File(aFolder, name + EXTENSION_BIN).toPath(), bytes);

        Properties tProperties = new Properties();
        tProperties.putAll(anInformation);
        tProperties.setProperty(KEY_CCSID, Integer.toString(ccsid));
        if (library == null) {
            tProperties.remove(KEY_LIBRARY);
        } else {
            tProperties.setProperty(KEY_LIBRARY, library);
        }

        try (OutputStream tStream = new FileOutputStream(new File(aFolder, name + EXTENSION_PROPERTIES))) {
            tProperties.store(tStream, PROPERTIES_COMMENT);
        }
    }

    public String getName() {
        return name;
    }

    public int getCcsid() {
        return ccsid;
    }

    public String getLibrary() {
        return library;
    }

    /**
     * Returns the used part of the user space.
     *
     * @return as many bytes as the header field <code>length</code> says
     */
    public byte[] getBytes() {
        return bytes.clone();
    }

    /**
     * Returns a test suite for the file: named like the file, in the library of
     * the <code>.properties</code>, without a connection.
     *
     * @return test suite (service program) the result belongs to
     */
    public I5ServiceProgram createServiceProgram() {
        return new I5ServiceProgram(name, new I5Library(library, null));
    }

    /**
     * Parses the user space.
     *
     * @param aServiceProgram test suite the result belongs to
     * @return result of the test suite
     * @throws Exception if the CCSID is not supported
     */
    public UnitTestSuite parse(I5ServiceProgram aServiceProgram) throws Exception {
        UnitTestResultParser parser = new UnitTestResultParser(new CharConverter(ccsid), CONNECTION_NAME);
        return parser.parse(bytes, aServiceProgram);
    }
}
