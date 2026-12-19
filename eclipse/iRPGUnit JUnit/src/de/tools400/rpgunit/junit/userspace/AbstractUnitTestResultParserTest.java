/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.junit.userspace;

import static org.junit.Assert.assertEquals;

import org.junit.Before;

import com.ibm.as400.access.CharConverter;

import de.tools400.rpgunit.core.jobs.ibmi.userspace.UnitTestResultParser;
import de.tools400.rpgunit.core.model.ibmi.I5Library;
import de.tools400.rpgunit.core.model.ibmi.I5ServiceProgram;
import de.tools400.rpgunit.core.model.local.Outcome;
import de.tools400.rpgunit.core.model.local.UnitTestCase;
import de.tools400.rpgunit.core.model.local.UnitTestCaseEvent;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.CallStackEntry;

/**
 * Common part of the tests of {@link UnitTestResultParser}: the parser and
 * helpers for building and checking the results.
 */
public abstract class AbstractUnitTestResultParserTest {

    protected static final String CONNECTION_NAME = "MYCONNECTION";

    private UnitTestResultParser parser;

    @Before
    public void setUp() throws Exception {
        parser = new UnitTestResultParser(new CharConverter(UserSpaceBuilder.CCSID), CONNECTION_NAME);
    }

    protected UnitTestSuite parse(byte[] aBytes) {
        I5ServiceProgram serviceProgram = new I5ServiceProgram("TESTSUITE", new I5Library("MYLIB", null));
        return parser.parse(aBytes, serviceProgram);
    }

    protected static CallStackEntry testProcedure(String aProcedure, String aStatementNumber) {
        return new CallStackEntry("TESTSUITE", "MYLIB", "TESTSUITE", "MYLIB", aProcedure, aStatementNumber).sourceMember("QTESTCASES", "MYLIB",
            "TESTSUITE");
    }

    protected static UnitTestCase singleTestCase(UnitTestSuite aSuite) {
        UnitTestCase[] testCases = aSuite.getUnitTestCases();
        assertEquals(1, testCases.length);
        return testCases[0];
    }

    protected static UnitTestCaseEvent singleEvent(UnitTestCase aTestCase) {
        UnitTestCaseEvent[] events = aTestCase.getUnitTestCaseEvents();
        assertEquals(1, events.length);
        return events[0];
    }

    protected static void assertEvent(UnitTestCaseEvent anEvent, Outcome anOutcome, String anAssertProcedure, int aStatementNumber) {
        assertEquals(anOutcome, anEvent.getOutcome());
        assertEquals(anAssertProcedure, anEvent.getAssertProcName());
        assertEquals(aStatementNumber, anEvent.getStatementNumber());
    }
}
