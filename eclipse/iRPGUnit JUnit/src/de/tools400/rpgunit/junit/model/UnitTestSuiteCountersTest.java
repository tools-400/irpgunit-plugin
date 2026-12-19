/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.junit.model;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.Test;

import de.tools400.rpgunit.core.model.ibmi.I5Library;
import de.tools400.rpgunit.core.model.ibmi.I5ServiceProgram;
import de.tools400.rpgunit.core.model.local.Outcome;
import de.tools400.rpgunit.core.model.local.UnitTestCase;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;

/**
 * Tests of the counters and the outcome of {@link UnitTestSuite} with skipped
 * test cases: adding test cases, updating them after a run of single test cases
 * and canceling.
 */
public class UnitTestSuiteCountersTest {

    @Test
    public void testAdd() {

        UnitTestSuite suite = suite(testCase("TEST_A", "S", 1), testCase("TEST_B", "K", 0), testCase("TEST_C", "F", 2));

        assertCounters(suite, 1, 0, 1, 3);
        assertTrue(suite.isSkipped());
        assertTrue(suite.isFailure());
        assertFalse(suite.isSuccessful());
        assertEquals(Outcome.FAILURE, suite.getOutcome());
    }

    @Test
    public void testOutcomeOfSuiteWithSkippedTestCase() {

        UnitTestSuite suite = suite(testCase("TEST_A", "S", 1), testCase("TEST_B", "K", 0));

        assertCounters(suite, 0, 0, 1, 1);
        assertTrue(suite.isSuccessful());
        assertEquals(Outcome.SKIPPED, suite.getOutcome());
    }

    /**
     * A run of a single test case turns a skipped test case into a successful
     * one and back.
     */
    @Test
    public void testUpdate() {

        UnitTestSuite suite = suite(testCase("TEST_A", "S", 1), testCase("TEST_B", "K", 0), testCase("TEST_C", "E", 0));
        assertCounters(suite, 0, 1, 1, 1);

        suite.updateUnitTestResult(suite(testCase("TEST_B", "S", 2)));
        assertCounters(suite, 0, 1, 0, 3);
        assertFalse(suite.isSkipped());
        assertEquals(Outcome.SUCCESS, testCaseOf(suite, "TEST_B").getOutcome());

        suite.updateUnitTestResult(suite(testCase("TEST_B", "K", 0)));
        assertCounters(suite, 0, 1, 1, 1);
        assertTrue(suite.isSkipped());
        assertEquals(Outcome.SKIPPED, testCaseOf(suite, "TEST_B").getOutcome());
        assertEquals(Outcome.ERROR, suite.getOutcome());
    }

    @Test
    public void testCancel() {

        UnitTestSuite suite = suite(testCase("TEST_A", "K", 0), testCase("TEST_B", "F", 1), testCase("TEST_C", "E", 0));

        suite.cancel();

        assertCounters(suite, 0, 0, 0, 0);
        assertFalse(suite.isSkipped());
        assertEquals(Outcome.CANCELED, suite.getOutcome());
        for (UnitTestCase testCase : suite.getUnitTestCases()) {
            assertEquals(Outcome.CANCELED, testCase.getOutcome());
        }
    }

    private static UnitTestSuite suite(UnitTestCase... aTestCases) {
        UnitTestSuite suite = new UnitTestSuite(new I5ServiceProgram("TESTSUITE", new I5Library("MYLIB", null)));
        for (UnitTestCase testCase : aTestCases) {
            suite.addUnitTestCase(testCase);
        }
        return suite;
    }

    private static UnitTestCase testCase(String aName, String anOutcome, int anAssertions) {
        UnitTestCase testCase = new UnitTestCase(aName);
        testCase.setOutcome(anOutcome);
        testCase.setAssertions(anAssertions);
        return testCase;
    }

    private static UnitTestCase testCaseOf(UnitTestSuite aSuite, String aName) {
        for (UnitTestCase testCase : aSuite.getUnitTestCases()) {
            if (testCase.getProcedure().equals(aName)) {
                return testCase;
            }
        }
        throw new IllegalArgumentException("No test case " + aName);
    }

    private static void assertCounters(UnitTestSuite aSuite, int aFailures, int anErrors, int aSkipped, int anAssertions) {
        assertEquals("failures", aFailures, aSuite.getNumberFailures());
        assertEquals("errors", anErrors, aSuite.getNumberErrors());
        assertEquals("skipped", aSkipped, aSuite.getNumberSkipped());
        assertEquals("assertions", anAssertions, aSuite.getNumberAssertions());
    }
}
