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

import java.util.ArrayList;
import java.util.List;

import org.eclipse.ui.views.properties.IPropertyDescriptor;
import org.eclipse.ui.views.properties.IPropertySource;
import org.junit.Test;

import de.tools400.rpgunit.core.Messages;
import de.tools400.rpgunit.core.model.ibmi.I5Library;
import de.tools400.rpgunit.core.model.ibmi.I5ServiceProgram;
import de.tools400.rpgunit.core.model.local.UnitTestCase;
import de.tools400.rpgunit.core.model.local.UnitTestCaseEvent;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;

/**
 * Tests of the properties, that the property sheet shows for test cases and
 * their events.
 */
public class UnitTestPropertiesTest {

    /**
     * Log and skip events are no assertions: the test case shows the number of
     * assertions written by the library, not the number of its events.
     */
    @Test
    public void testAssertionsOfTestCaseWithLogAndSkipEvents() {

        UnitTestCase testCase = testCase("K", 1);
        testCase.addUnitTestCaseEvent(event("S", null, "assert", ""));
        testCase.addUnitTestCaseEvent(event("L", "D", "logDebug", "Debug message"));
        testCase.addUnitTestCaseEvent(event("L", "I", "logInfo", "Info message"));
        testCase.addUnitTestCaseEvent(event("K", null, "skip", "Skipped"));

        assertEquals("1", propertyValue(testCase, Messages.Number_of_assertions));
    }

    @Test
    public void testLabelsOfLogAndSkipEvents() {

        UnitTestCase testCase = testCase("K", 0);
        UnitTestCaseEvent log = event("L", "W", "logWarning", "Warning message");
        UnitTestCaseEvent skip = event("K", null, "skip", "Skipped");
        testCase.addUnitTestCaseEvent(log);
        testCase.addUnitTestCaseEvent(skip);

        for (UnitTestCaseEvent event : new UnitTestCaseEvent[] { log, skip }) {
            List<String> labels = labels(event);
            assertTrue(labels.toString(), labels.contains(Messages.Procedure));
            assertTrue(labels.toString(), labels.contains(Messages.Message));
            assertFalse(labels.toString(), labels.contains(Messages.AssertProcName));
            assertFalse(labels.toString(), labels.contains(Messages.Error_message));
        }
        assertTrue(labels(log).contains(Messages.Log_level));
        assertEquals(skip.getAssertProcNameUI(), propertyValue(skip, Messages.Procedure));
    }

    @Test
    public void testLabelsOfFailureEvent() {

        UnitTestCase testCase = testCase("F", 1);
        UnitTestCaseEvent failure = event("F", null, "assertEqual", "Expected 1, but was 2.");
        testCase.addUnitTestCaseEvent(failure);

        List<String> labels = labels(failure);
        assertTrue(labels.toString(), labels.contains(Messages.AssertProcName));
        assertTrue(labels.toString(), labels.contains(Messages.Error_message));
        assertFalse(labels.toString(), labels.contains(Messages.Log_level));
    }

    private static UnitTestCase testCase(String anOutcome, int anAssertions) {
        UnitTestSuite suite = new UnitTestSuite(new I5ServiceProgram("TESTSUITE", new I5Library("MYLIB", null)));
        UnitTestCase testCase = new UnitTestCase("TEST_A");
        testCase.setOutcome(anOutcome);
        testCase.setAssertions(anAssertions);
        suite.addUnitTestCase(testCase);
        return testCase;
    }

    private static UnitTestCaseEvent event(String anOutcome, String aLogLevel, String anAssertProcedure, String aMessage) {
        UnitTestCaseEvent event = new UnitTestCaseEvent();
        event.setOutcome(anOutcome);
        if (aLogLevel != null) {
            event.setLogLevel(aLogLevel);
        }
        event.setAssertProcName(anAssertProcedure);
        event.setMessage(aMessage);
        return event;
    }

    private static List<String> labels(IPropertySource aSource) {
        List<String> labels = new ArrayList<>();
        for (IPropertyDescriptor descriptor : aSource.getPropertyDescriptors()) {
            labels.add(descriptor.getDisplayName());
        }
        return labels;
    }

    private static Object propertyValue(IPropertySource aSource, String aLabel) {
        for (IPropertyDescriptor descriptor : aSource.getPropertyDescriptors()) {
            if (aLabel.equals(descriptor.getDisplayName())) {
                return aSource.getPropertyValue(descriptor.getId());
            }
        }
        throw new IllegalArgumentException("No property " + aLabel);
    }
}
