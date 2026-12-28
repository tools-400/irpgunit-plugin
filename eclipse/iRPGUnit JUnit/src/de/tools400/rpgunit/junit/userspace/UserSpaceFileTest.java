/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.junit.userspace;

import static org.junit.Assert.assertArrayEquals;
import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;
import static org.junit.Assert.fail;

import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Properties;

import org.junit.After;
import org.junit.Before;
import org.junit.Rule;
import org.junit.Test;
import org.junit.rules.TemporaryFolder;

import de.tools400.rpgunit.core.jobs.ibmi.FileUnitTestRunner;
import de.tools400.rpgunit.core.jobs.ibmi.userspace.UserSpaceFile;
import de.tools400.rpgunit.core.model.ibmi.I5ServiceProgram;
import de.tools400.rpgunit.core.model.local.Outcome;
import de.tools400.rpgunit.core.model.local.UnitTestCase;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.Event;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.TestCase;

/**
 * Tests of {@link UserSpaceFile} and {@link FileUnitTestRunner}, the hidden
 * test mode of the view, that loads result user spaces from files, and of
 * saving result user spaces.
 */
public class UserSpaceFileTest {

    @Rule
    public TemporaryFolder temporaryFolder = new TemporaryFolder();

    private File folder;
    private String savedFakeUserSpaceDir;
    private String savedDumpUserSpaceDir;

    @Before
    public void setUp() throws Exception {
        folder = temporaryFolder.getRoot();
        savedFakeUserSpaceDir = System.getProperty(UserSpaceFile.FAKE_USER_SPACE_DIR);
        savedDumpUserSpaceDir = System.getProperty(UserSpaceFile.DUMP_USER_SPACE_DIR);
    }

    @After
    public void tearDown() throws Exception {
        restoreProperty(UserSpaceFile.FAKE_USER_SPACE_DIR, savedFakeUserSpaceDir);
        restoreProperty(UserSpaceFile.DUMP_USER_SPACE_DIR, savedDumpUserSpaceDir);
    }

    private static void restoreProperty(String aKey, String aValue) {
        if (aValue == null) {
            System.clearProperty(aKey);
        } else {
            System.setProperty(aKey, aValue);
        }
    }

    @Test
    public void testReadAndParse() throws Exception {

        byte[] bytes = userSpace();
        write("TESTPGM28_v7", bytes, "ccsid=37\nlibrary=MYLIB\n");

        UserSpaceFile file = UserSpaceFile.read(folder, "TESTPGM28_v7");

        assertEquals("TESTPGM28_v7", file.getName());
        assertEquals(37, file.getCcsid());
        assertEquals("MYLIB", file.getLibrary());
        assertArrayEquals(bytes, file.getBytes());

        I5ServiceProgram serviceProgram = file.createServiceProgram();
        assertEquals("TESTPGM28_V7", serviceProgram.getName());
        assertEquals("MYLIB", serviceProgram.getLibrary().getName());
        assertNull(serviceProgram.getLibrary().getConnection());

        UnitTestSuite suite = file.parse(serviceProgram);
        assertEquals(1, suite.getNumberSkipped());
        assertEquals(UserSpaceFile.CONNECTION_NAME, suite.getSpooledFile().getConnectionName());
    }

    @Test
    public void testLibraryMissing() throws Exception {

        write("TESTPGM28_v7", userSpace(), "ccsid=37\n");

        assertEquals("FAKE", UserSpaceFile.read(folder, "TESTPGM28_v7").getLibrary());
    }

    /**
     * Only as many bytes as the header field <code>length</code> says belong to
     * the user space, like the runner reads them.
     */
    @Test
    public void testBytesBehindTheLengthAreIgnored() throws Exception {

        byte[] bytes = userSpace();
        byte[] longer = Arrays.copyOf(bytes, bytes.length + 100);
        write("TESTPGM28_v7", longer, "ccsid=37\n");

        assertArrayEquals(bytes, UserSpaceFile.read(folder, "TESTPGM28_v7").getBytes());
    }

    @Test
    public void testFileShorterThanLength() throws Exception {

        byte[] bytes = userSpace();
        write("TESTPGM28_v7", Arrays.copyOf(bytes, bytes.length - 1), "ccsid=37\n");

        assertReadFails("TESTPGM28_v7");
    }

    @Test
    public void testCcsidMissingOrInvalid() throws Exception {

        write("NO_CCSID_v7", userSpace(), "library=MYLIB\n");
        assertReadFails("NO_CCSID_v7");

        write("BAD_CCSID_v7", userSpace(), "ccsid=abc\n");
        assertReadFails("BAD_CCSID_v7");
    }

    @Test
    public void testListNames() throws Exception {

        write("TESTPGM29_v7", userSpace(), "ccsid=37\n");
        write("TESTPGM28-CONTINUE_v7", userSpace(), "ccsid=37\n");
        Files.write(new File(folder, "TESTPGM28_JENKINS1.xml").toPath(), new byte[] { 1 });
        assertTrue(new File(folder, "DIRECTORY.bin").mkdir());

        assertArrayEquals(new String[] { "TESTPGM28-CONTINUE_v7", "TESTPGM29_v7" }, UserSpaceFile.listNames(folder));
        assertEquals(0, UserSpaceFile.listNames(new File(folder, "missing")).length);
    }

    /**
     * The name of a service program is in upper case, the file name need not
     * be.
     */
    @Test
    public void testFindName() throws Exception {

        write("TESTPGM28_v7", userSpace(), "ccsid=37\n");

        assertEquals("TESTPGM28_v7", UserSpaceFile.findName(folder, "TESTPGM28_V7"));
        try {
            UserSpaceFile.findName(folder, "TESTPGM29_V7");
            fail("A missing file must be reported.");
        } catch (IOException e) {
            // expected
        }
    }

    @Test
    public void testFakeMode() throws Exception {

        System.clearProperty(UserSpaceFile.FAKE_USER_SPACE_DIR);
        assertFalse(UserSpaceFile.isFakeMode());
        assertNull(UserSpaceFile.getFakeUserSpaceDir());

        System.setProperty(UserSpaceFile.FAKE_USER_SPACE_DIR, " ");
        assertFalse(UserSpaceFile.isFakeMode());

        System.setProperty(UserSpaceFile.FAKE_USER_SPACE_DIR, folder.getPath());
        assertTrue(UserSpaceFile.isFakeMode());
        assertEquals(folder, UserSpaceFile.getFakeUserSpaceDir());
    }

    /**
     * A rerun from the view reads the file of the test suite again, also for a
     * run of selected test cases.
     */
    @Test
    public void testRunnerReadsTheFileAgain() throws Exception {

        write("TESTPGM28_v7", userSpace(), "ccsid=37\n");
        I5ServiceProgram serviceProgram = UserSpaceFile.read(folder, "TESTPGM28_v7").createServiceProgram();

        byte[] changed = UserSpaceBuilder.version(7).testCase(new TestCase("TEST_A", 'S').assertions(1).event(Event.success("assert"))).build();
        write("TESTPGM28_v7", changed, "ccsid=37\n");

        FileUnitTestRunner runner = new FileUnitTestRunner(folder);
        assertTrue(runner.isAvailable());
        assertTrue(runner.updateLibrary(null));

        UnitTestSuite suite = runner.runRemoteUnitTestSuite(serviceProgram);
        assertEquals(0, suite.getNumberSkipped());
        UnitTestCase[] testCases = suite.getUnitTestCases();
        assertEquals(1, testCases.length);
        assertEquals(Outcome.SUCCESS, testCases[0].getOutcome());

        UnitTestSuite selected = runner.runRemoteUnitTestCases(serviceProgram, Arrays.asList("TEST_A"));
        assertEquals(1, selected.getUnitTestCases().length);
    }

    /**
     * What {@link UserSpaceFile#write(File, Map)} writes,
     * {@link UserSpaceFile#read(File, String)} reads again: the
     * <code>.bin</code> holds exactly the bytes, the <code>.properties</code>
     * the CCSID, the library and the informational keys, also with characters
     * that the properties file escapes.
     */
    @Test
    public void testWriteAndRead() throws Exception {

        byte[] bytes = userSpace();
        Map<String, String> information = new LinkedHashMap<>();
        information.put("command", "RUCALLTST TSTPGM(MYLIB/#SUITE) XMLSTMF('/tmp/a:b.log')");
        information.put("procedures", "test_\u00E4");

        UserSpaceFile.of("TESTPGM28", bytes, 37, "MYLIB").write(folder, information);

        assertArrayEquals(bytes, Files.readAllBytes(new File(folder, "TESTPGM28.bin").toPath()));

        UserSpaceFile file = UserSpaceFile.read(folder, "TESTPGM28");
        assertEquals("TESTPGM28", file.getName());
        assertEquals(37, file.getCcsid());
        assertEquals("MYLIB", file.getLibrary());
        assertArrayEquals(bytes, file.getBytes());
        assertEquals(1, file.parse(file.createServiceProgram()).getNumberSkipped());

        Properties properties = loadProperties("TESTPGM28");
        assertEquals("RUCALLTST TSTPGM(MYLIB/#SUITE) XMLSTMF('/tmp/a:b.log')", properties.getProperty("command"));
        assertEquals("test_\u00E4", properties.getProperty("procedures"));
        assertEquals(4, properties.size());
    }

    /**
     * Every run replaces the files of the test suite.
     */
    @Test
    public void testWriteOverwrites() throws Exception {

        UserSpaceFile.of("TESTPGM28", userSpace(), 37, "MYLIB").write(folder, singleInformation("procedures", "*ALL"));

        byte[] changed = UserSpaceBuilder.version(7).testCase(new TestCase("TEST_A", 'S').assertions(1).event(Event.success("assert"))).build();
        UserSpaceFile.of("TESTPGM28", changed, 37, null).write(folder, singleInformation("procedures", "TEST_A"));

        assertArrayEquals(changed, Files.readAllBytes(new File(folder, "TESTPGM28.bin").toPath()));
        UserSpaceFile file = UserSpaceFile.read(folder, "TESTPGM28");
        assertArrayEquals(changed, file.getBytes());
        assertEquals("FAKE", file.getLibrary());
        assertEquals("TEST_A", loadProperties("TESTPGM28").getProperty("procedures"));
    }

    @Test
    public void testWriteCreatesFolder() throws Exception {

        File subFolder = new File(new File(folder, "missing"), "dumps");

        UserSpaceFile.of("TESTPGM28", userSpace(), 37, "MYLIB").write(subFolder, new LinkedHashMap<String, String>());

        assertEquals("MYLIB", UserSpaceFile.read(subFolder, "TESTPGM28").getLibrary());
    }

    /**
     * The keys <code>ccsid</code> and <code>library</code> belong to the user
     * space, not to the informational keys.
     */
    @Test
    public void testCcsidAndLibraryWin() throws Exception {

        Map<String, String> information = new LinkedHashMap<>();
        information.put("ccsid", "1141");
        information.put("library", "OTHERLIB");

        UserSpaceFile.of("TESTPGM28", userSpace(), 37, "MYLIB").write(folder, information);
        UserSpaceFile file = UserSpaceFile.read(folder, "TESTPGM28");
        assertEquals(37, file.getCcsid());
        assertEquals("MYLIB", file.getLibrary());

        UserSpaceFile.of("TESTPGM28", userSpace(), 37, null).write(folder, information);
        assertEquals("FAKE", UserSpaceFile.read(folder, "TESTPGM28").getLibrary());
    }

    @Test
    public void testDumpUserSpaceDir() throws Exception {

        System.clearProperty(UserSpaceFile.DUMP_USER_SPACE_DIR);
        assertNull(UserSpaceFile.getDumpUserSpaceDir());

        System.setProperty(UserSpaceFile.DUMP_USER_SPACE_DIR, " ");
        assertNull(UserSpaceFile.getDumpUserSpaceDir());

        System.setProperty(UserSpaceFile.DUMP_USER_SPACE_DIR, folder.getPath());
        assertEquals(folder, UserSpaceFile.getDumpUserSpaceDir());
    }

    private static Map<String, String> singleInformation(String aKey, String aValue) {
        Map<String, String> information = new LinkedHashMap<>();
        information.put(aKey, aValue);
        return information;
    }

    private Properties loadProperties(String aName) throws IOException {
        Properties properties = new Properties();
        try (InputStream stream = new FileInputStream(new File(folder, aName + ".properties"))) {
            properties.load(stream);
        }
        return properties;
    }

    private static byte[] userSpace() {
        return UserSpaceBuilder.version(7).spooledFile("MYSYSTEM", "RPGUNIT", 1, "QZRCSRVS", "MYUSER", "123456")
            .testCase(new TestCase("TEST_SKIP", 'K').event(Event.skip("Skipped"))).build();
    }

    private void write(String aName, byte[] aBytes, String aProperties) throws IOException {
        Files.write(new File(folder, aName + ".bin").toPath(), aBytes);
        Files.write(new File(folder, aName + ".properties").toPath(), aProperties.getBytes(StandardCharsets.ISO_8859_1));
    }

    private void assertReadFails(String aName) {
        try {
            UserSpaceFile.read(folder, aName);
            fail("Reading " + aName + " must fail.");
        } catch (IOException e) {
            // expected
        }
    }
}
