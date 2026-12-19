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
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;
import static org.junit.Assert.fail;

import org.junit.Test;

import de.tools400.rpgunit.core.model.local.LogLevel;
import de.tools400.rpgunit.core.model.local.Outcome;
import de.tools400.rpgunit.core.model.local.UnitTestCase;
import de.tools400.rpgunit.core.model.local.UnitTestCaseEvent;

/**
 * Tests of {@link Outcome} and {@link LogLevel} and of how test cases and
 * events accept them.
 */
public class OutcomeTest {

    /**
     * From the highest to the lowest weight.
     */
    private static final Outcome[] ORDER = { Outcome.NOT_YET_RUN, Outcome.CANCELED, Outcome.ERROR, Outcome.FAILURE, Outcome.SKIPPED, Outcome.SUCCESS,
        Outcome.LOG };

    @Test
    public void testMax() {
        for (int i = 0; i < ORDER.length; i++) {
            for (int j = i; j < ORDER.length; j++) {
                assertEquals(ORDER[i], Outcome.max(ORDER[i], ORDER[j]));
                assertEquals(ORDER[i], Outcome.max(ORDER[j], ORDER[i]));
            }
            assertEquals(ORDER[i], Outcome.max(ORDER[i], null));
            assertEquals(ORDER[i], Outcome.max(null, ORDER[i]));
        }
        assertEquals(ORDER.length, Outcome.values().length);
    }

    @Test
    public void testFind() {
        assertEquals(Outcome.SUCCESS, Outcome.find("S"));
        assertEquals(Outcome.FAILURE, Outcome.find("F"));
        assertEquals(Outcome.ERROR, Outcome.find("E"));
        assertEquals(Outcome.SKIPPED, Outcome.find("K"));
        assertEquals(Outcome.LOG, Outcome.find("L"));
        assertNull(Outcome.find("Z"));
    }

    @Test
    public void testIsTestCaseOutcome() {
        for (Outcome outcome : Outcome.values()) {
            assertEquals(outcome.name(), outcome != Outcome.LOG, outcome.isTestCaseOutcome());
        }
    }

    @Test
    public void testLogLevelFind() {
        assertEquals(LogLevel.DEBUG, LogLevel.find("D"));
        assertEquals(LogLevel.INFO, LogLevel.find("I"));
        assertEquals(LogLevel.WARNING, LogLevel.find("W"));
        assertNull(LogLevel.find("X"));
        assertNull(LogLevel.find(" "));
        assertNull(LogLevel.find(null));
    }

    @Test
    public void testTestCaseRejectsLogOutcome() {

        UnitTestCase testCase = new UnitTestCase("TEST_A");
        testCase.setOutcome("K");
        assertEquals(Outcome.SKIPPED, testCase.getOutcome());
        assertTrue(testCase.isSkipped());

        for (String outcome : new String[] { "L", "Z" }) {
            try {
                testCase.setOutcome(outcome);
                fail("Outcome '" + outcome + "' must be rejected.");
            } catch (IllegalArgumentException e) {
                assertEquals(Outcome.SKIPPED, testCase.getOutcome());
            }
        }
    }

    @Test
    public void testEventAcceptsSkipAndLog() {

        UnitTestCaseEvent skip = new UnitTestCaseEvent();
        skip.setOutcome("K");
        assertTrue(skip.isSkipped());
        assertFalse(skip.isLogEvent());

        UnitTestCaseEvent log = new UnitTestCaseEvent();
        log.setOutcome("L");
        log.setLogLevel("W");
        assertTrue(log.isLogEvent());
        assertFalse(log.isSkipped());
        assertFalse(log.isSuccessful());
        assertEquals(LogLevel.WARNING, log.getLogLevel());

        try {
            log.setLogLevel("X");
            fail("Log level 'X' must be rejected.");
        } catch (IllegalArgumentException e) {
            assertEquals(LogLevel.WARNING, log.getLogLevel());
        }
    }
}
