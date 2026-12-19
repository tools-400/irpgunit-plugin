/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.jobs.ibmi;

import java.util.List;

import de.tools400.rpgunit.core.model.ibmi.I5LibraryList;
import de.tools400.rpgunit.core.model.ibmi.I5ServiceProgram;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;

/**
 * Runs the test suites for <code>RunUnitTestsJob</code>: on an IBM i
 * ({@link RPGUnitTestRunner}) or, in the hidden test mode, from files
 * ({@link FileUnitTestRunner}).
 */
public interface IUnitTestRunner {

    /**
     * Returns whether the test driver can be found.
     *
     * @return <code>true</code>, if the tests can be run
     */
    public boolean isAvailable();

    /**
     * Looks for the test driver with the library list of the test suite.
     *
     * @param libraryList execution library list of the test suite
     * @return <code>true</code>, if the tests can be run
     */
    public boolean updateLibrary(I5LibraryList libraryList);

    public UnitTestSuite runRemoteUnitTestSuite(I5ServiceProgram aServiceProgram) throws Exception;

    public UnitTestSuite runRemoteUnitTestCases(I5ServiceProgram aServiceProgram, List<String> aListOfProcedure) throws Exception;
}
