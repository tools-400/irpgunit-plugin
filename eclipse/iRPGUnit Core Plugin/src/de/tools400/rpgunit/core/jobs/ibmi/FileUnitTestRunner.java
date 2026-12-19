/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.jobs.ibmi;

import java.io.File;
import java.util.List;

import de.tools400.rpgunit.core.jobs.ibmi.userspace.UserSpaceFile;
import de.tools400.rpgunit.core.model.ibmi.I5LibraryList;
import de.tools400.rpgunit.core.model.ibmi.I5ServiceProgram;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;

/**
 * Runner of the hidden test mode: "runs" a test suite by reading its result
 * again from <code>&lt;folder&gt;/&lt;test suite&gt;.bin</code>, so that a
 * rerun from the view reloads a replaced file. It runs no tests; all test cases
 * of the file are returned, also for a run of selected test cases.
 */
public class FileUnitTestRunner implements IUnitTestRunner {

    private final File folder;

    public FileUnitTestRunner(File aFolder) {
        folder = aFolder;
    }

    @Override
    public boolean isAvailable() {
        return true;
    }

    @Override
    public boolean updateLibrary(I5LibraryList libraryList) {
        return true;
    }

    @Override
    public UnitTestSuite runRemoteUnitTestSuite(I5ServiceProgram aServiceProgram) throws Exception {
        String tName = UserSpaceFile.findName(folder, aServiceProgram.getName());
        return UserSpaceFile.read(folder, tName).parse(aServiceProgram);
    }

    @Override
    public UnitTestSuite runRemoteUnitTestCases(I5ServiceProgram aServiceProgram, List<String> aListOfProcedure) throws Exception {
        return runRemoteUnitTestSuite(aServiceProgram);
    }

    @Override
    public String toString() {
        return folder.getPath();
    }
}
