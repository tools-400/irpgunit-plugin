/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.junit.userspace;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;
import static org.junit.Assert.fail;

import java.nio.charset.Charset;

import org.junit.Test;

import de.tools400.rpgunit.core.exceptions.InvalidUserSpaceException;
import de.tools400.rpgunit.core.jobs.ibmi.userspace.UnitTestResultParser;
import de.tools400.rpgunit.core.model.local.LogLevel;
import de.tools400.rpgunit.core.model.local.Outcome;
import de.tools400.rpgunit.core.model.local.UnitTestCase;
import de.tools400.rpgunit.core.model.local.UnitTestCaseEvent;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.CallStackEntry;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.Event;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.TestCase;

/**
 * Tests of {@link UnitTestResultParser} for the user space version 7: skipped
 * test cases, skip events and log events (SPEC.md of issue 25, section 5).
 */
public class UnitTestResultParserV7Test extends AbstractUnitTestResultParserTest {

    private static final Charset EBCDIC = Charset.forName("IBM037");

    @Test
    public void testNumberSkippedWithSourceMember() {

        byte[] bytes = UserSpaceBuilder.version(7)
            .testCase(new TestCase("TEST_A", 'K').event(Event.skip("Skipped A.").callStack(testProcedure("TEST_A", "100"))))
            .testCase(new TestCase("TEST_B", 'S').assertions(1).event(Event.success("assert").callStack(testProcedure("TEST_B", "200")))).build();

        UnitTestSuite suite = parse(bytes);

        assertEquals(1, suite.getNumberSkipped());
        assertEquals(2, suite.getRuns());
        assertEquals("TESTSUITE", suite.getServiceProgram().getSourceMember());
    }

    /**
     * With a source stream file the path follows the header. The parser must
     * still find <code>numSkipped</code> at offset 154; else the assertion of
     * the parser fails (the launch runs with <code>-ea</code>).
     */
    @Test
    public void testNumberSkippedWithSourceStreamFile() {

        byte[] bytes = UserSpaceBuilder.version(7).sourceStreamFile("/home/myuser/tests/testsuite.rpgle")
            .testCase(new TestCase("TEST_A", 'K')
                .event(Event.skip("Skipped A.").callStack(new CallStackEntry("TESTSUITE", "MYLIB", "TESTSUITE", "MYLIB", "TEST_A", "12")
                    .sourceStreamFile("/home/myuser/tests/testsuite.rpgle"))))
            .build();

        UnitTestSuite suite = parse(bytes);

        assertEquals(1, suite.getNumberSkipped());
        assertEquals("/home/myuser/tests/testsuite.rpgle", suite.getServiceProgram().getSourceStreamFile());
    }

    @Test
    public void testSkippedTestCase() {

        byte[] bytes = UserSpaceBuilder.version(7)
            .testCase(
                new TestCase("TEST_SKIP", 'K').event(Event.skip("Not available on this release.").callStack(testProcedure("TEST_SKIP", "4000"))))
            .build();

        UnitTestSuite suite = parse(bytes);

        assertEquals(1, suite.getNumberSkipped());
        assertEquals(1, suite.getRuns());
        assertEquals(0, suite.getNumberFailures());
        assertEquals(0, suite.getNumberErrors());
        assertTrue(suite.isSkipped());
        assertTrue(suite.isSuccessful());
        assertEquals(Outcome.SKIPPED, suite.getOutcome());

        UnitTestCase testCase = singleTestCase(suite);
        assertEquals(Outcome.SKIPPED, testCase.getOutcome());
        assertTrue(testCase.isSkipped());
        assertFalse(testCase.isSuccessful());
        assertEquals(0, testCase.getAssertions());
        assertEquals(4000, testCase.getStatementNumber());
        assertEquals("Not available on this release.", testCase.getSkipMessage());

        UnitTestCaseEvent event = singleEvent(testCase);
        assertEvent(event, Outcome.SKIPPED, "skip", 4000);
        assertTrue(event.isSkipped());
        assertFalse(event.isLogEvent());
        assertEquals("Not available on this release.", event.getMessage());
        assertNull(event.getLogLevel());
        assertNull(event.getMessageSender());
        assertNull(event.getMessageReceiver());
        assertNull(event.getExpected());
        assertNull(event.getActual());
    }

    @Test
    public void testSkipWithoutMessage() {

        byte[] bytes = UserSpaceBuilder.version(7)
            .testCase(new TestCase("TEST_SKIP", 'K').event(Event.skip(null).callStack(testProcedure("TEST_SKIP", "5200")))).build();

        UnitTestCase testCase = singleTestCase(parse(bytes));

        assertEquals("", testCase.getSkipMessage());
        assertEvent(singleEvent(testCase), Outcome.SKIPPED, "skip", 5200);
    }

    @Test
    public void testLogEvents() {

        byte[] bytes = UserSpaceBuilder.version(7)
            .testCase(new TestCase("TEST_LOG", 'S').assertions(1).event(Event.logDebug("x = 1").callStack(testProcedure("TEST_LOG", "9200")))
                .event(Event.success("assert").callStack(testProcedure("TEST_LOG", "9300")))
                .event(Event.logInfo("Checking the precondition").callStack(testProcedure("TEST_LOG", "9400")))
                .event(Event.logWarning("Test data incomplete, using defaults").callStack(testProcedure("TEST_LOG", "9500"))))
            .build();

        UnitTestSuite suite = parse(bytes);

        assertEquals(1, suite.getNumberAssertions());
        assertEquals(0, suite.getNumberSkipped());
        assertEquals(0, suite.getNumberFailures());
        assertEquals(0, suite.getNumberErrors());
        assertTrue(suite.isSuccessful());
        assertEquals(Outcome.SUCCESS, suite.getOutcome());

        UnitTestCase testCase = singleTestCase(suite);
        assertEquals(Outcome.SUCCESS, testCase.getOutcome());
        assertEquals(1, testCase.getAssertions());
        assertNull(testCase.getSkipMessage());

        UnitTestCaseEvent[] events = testCase.getUnitTestCaseEvents();
        assertEquals(4, events.length);
        assertLogEvent(events[0], LogLevel.DEBUG, "logDebug", "x = 1", 9200);
        assertEvent(events[1], Outcome.SUCCESS, "assert", 9300);
        assertNull(events[1].getLogLevel());
        assertLogEvent(events[2], LogLevel.INFO, "logInfo", "Checking the precondition", 9400);
        assertLogEvent(events[3], LogLevel.WARNING, "logWarning", "Test data incomplete, using defaults", 9500);
    }

    /**
     * With <code>ONFAILURE(*CONTINUE)</code> a test case can fail and be
     * skipped later. The plug-in keeps the outcome that the library wrote.
     */
    @Test
    public void testMixedEventsKeepTheirOrder() {

        byte[] bytes = UserSpaceBuilder.version(7)
            .testCase(new TestCase("TEST_MIXED", 'F').assertions(2).event(Event.success("assertTrue").callStack(testProcedure("TEST_MIXED", "100")))
                .event(Event.logInfo("Before the failure").callStack(testProcedure("TEST_MIXED", "200")))
                .event(Event.failure("assert", "Failure before skip").callStack(testProcedure("TEST_MIXED", "300")))
                .event(Event.logWarning("After the failure").callStack(testProcedure("TEST_MIXED", "400")))
                .event(Event.skip("Skipped after a failure").callStack(testProcedure("TEST_MIXED", "500"))))
            .build();

        UnitTestSuite suite = parse(bytes);

        assertEquals(1, suite.getNumberFailures());
        assertEquals(0, suite.getNumberSkipped());
        assertEquals(Outcome.FAILURE, suite.getOutcome());

        UnitTestCase testCase = singleTestCase(suite);
        assertEquals(Outcome.FAILURE, testCase.getOutcome());
        assertEquals(300, testCase.getStatementNumber());

        UnitTestCaseEvent[] events = testCase.getUnitTestCaseEvents();
        assertEquals(5, events.length);
        assertEvent(events[0], Outcome.SUCCESS, "assertTrue", 100);
        assertLogEvent(events[1], LogLevel.INFO, "logInfo", "Before the failure", 200);
        assertEvent(events[2], Outcome.FAILURE, "assert", 300);
        assertLogEvent(events[3], LogLevel.WARNING, "logWarning", "After the failure", 400);
        assertEvent(events[4], Outcome.SKIPPED, "skip", 500);
        assertEquals("Skipped after a failure", testCase.getSkipMessage());
    }

    @Test
    public void testSkipInSetUpSuite() {

        String message = "No connection to the test server.";
        UserSpaceBuilder builder = UserSpaceBuilder.version(7);
        for (String name : new String[] { "TEST_A", "TEST_B", "TEST_C" }) {
            builder.testCase(new TestCase(name, 'K').event(Event.skip(message).callStack(testProcedure("SETUPSUITE", "700"))));
        }

        UnitTestSuite suite = parse(builder.build());

        assertEquals(3, suite.getNumberSkipped());
        assertEquals(3, suite.getRuns());
        assertTrue(suite.isSuccessful());
        assertEquals(Outcome.SKIPPED, suite.getOutcome());
        for (UnitTestCase testCase : suite.getUnitTestCases()) {
            assertEquals(Outcome.SKIPPED, testCase.getOutcome());
            assertEquals(message, testCase.getSkipMessage());
            assertEquals(700, testCase.getStatementNumber());
        }
    }

    /**
     * Log events of <code>setUpSuite</code> come before the events of the first
     * test case, also when that test case is skipped, log events of
     * <code>tearDownSuite</code> after the events of the last test case.
     */
    @Test
    public void testLogEventsOfSuiteProcedures() {

        byte[] bytes = UserSpaceBuilder.version(7)
            .testCase(new TestCase("TEST_A", 'K').event(Event.logInfo("Suite set up").callStack(testProcedure("SETUPSUITE", "10")))
                .event(Event.logDebug("Set up").callStack(testProcedure("SETUP", "20")))
                .event(Event.skip("Skipped A").callStack(testProcedure("TEST_A", "30"))))
            .testCase(new TestCase("TEST_B", 'S').assertions(1).event(Event.success("assert").callStack(testProcedure("TEST_B", "40")))
                .event(Event.logDebug("Tear down").callStack(testProcedure("TEARDOWN", "50")))
                .event(Event.logWarning("Suite torn down").callStack(testProcedure("TEARDOWNSUITE", "60"))))
            .build();

        UnitTestCase[] testCases = parse(bytes).getUnitTestCases();
        assertEquals(2, testCases.length);

        UnitTestCaseEvent[] eventsA = testCases[0].getUnitTestCaseEvents();
        assertEquals(3, eventsA.length);
        assertLogEvent(eventsA[0], LogLevel.INFO, "logInfo", "Suite set up", 10);
        assertEquals("SETUPSUITE", eventsA[0].getCallStack().get(0).getProcedure());
        assertLogEvent(eventsA[1], LogLevel.DEBUG, "logDebug", "Set up", 20);
        assertEvent(eventsA[2], Outcome.SKIPPED, "skip", 30);

        UnitTestCaseEvent[] eventsB = testCases[1].getUnitTestCaseEvents();
        assertEquals(3, eventsB.length);
        assertEvent(eventsB[0], Outcome.SUCCESS, "assert", 40);
        assertLogEvent(eventsB[1], LogLevel.DEBUG, "logDebug", "Tear down", 50);
        assertLogEvent(eventsB[2], LogLevel.WARNING, "logWarning", "Suite torn down", 60);
        assertEquals("TEARDOWNSUITE", eventsB[2].getCallStack().get(0).getProcedure());
    }

    /**
     * When <code>setUpSuite</code> fails, its log events stay with the pseudo
     * test case of the error.
     */
    @Test
    public void testLogEventsOfFailedSetUpSuite() {

        byte[] bytes = UserSpaceBuilder.version(7)
            .testCase(new TestCase("setUpSuite", 'E').event(Event.logInfo("Connecting").callStack(testProcedure("SETUPSUITE", "10")))
                .event(Event.error("Connection refused.").callStack(testProcedure("SETUPSUITE", "20"))))
            .build();

        UnitTestSuite suite = parse(bytes);
        assertEquals(1, suite.getNumberErrors());

        UnitTestCase testCase = singleTestCase(suite);
        assertEquals(Outcome.ERROR, testCase.getOutcome());

        UnitTestCaseEvent[] events = testCase.getUnitTestCaseEvents();
        assertEquals(2, events.length);
        assertLogEvent(events[0], LogLevel.INFO, "logInfo", "Connecting", 10);
        assertEquals(Outcome.ERROR, events[1].getOutcome());
        assertEquals("Connection refused.", events[1].getMessage());
    }

    /**
     * In JUnit style the library leaves out the success events, but always
     * writes skip and log events.
     */
    @Test
    public void testJUnitStyle() {

        byte[] bytes = UserSpaceBuilder.version(7)
            .testCase(new TestCase("TEST_A", 'S').assertions(2).event(Event.logInfo("Only the log").callStack(testProcedure("TEST_A", "10"))))
            .testCase(new TestCase("TEST_B", 'K').event(Event.skip("Skipped B").callStack(testProcedure("TEST_B", "20")))).build();

        UnitTestSuite suite = parse(bytes);
        assertEquals(2, suite.getNumberAssertions());
        assertEquals(1, suite.getNumberSkipped());

        UnitTestCase[] testCases = suite.getUnitTestCases();
        assertLogEvent(singleEvent(testCases[0]), LogLevel.INFO, "logInfo", "Only the log", 10);
        assertEvent(singleEvent(testCases[1]), Outcome.SKIPPED, "skip", 20);
    }

    /**
     * A runtime error and then a misplaced <code>skip()</code> in
     * <code>tearDown</code> give two error events in one test case.
     */
    @Test
    public void testTwoErrorEvents() {

        byte[] bytes = UserSpaceBuilder.version(7)
            .testCase(new TestCase("TEST_ERRORS", 'E').event(Event.error("Attempt to divide by zero.").callStack(testProcedure("TEST_ERRORS", "10")))
                .event(Event.error("skip() is only allowed in test procedures and setUpSuite").callStack(testProcedure("TEARDOWN", "20"))))
            .build();

        UnitTestSuite suite = parse(bytes);
        assertEquals(1, suite.getNumberErrors());
        assertEquals(0, suite.getNumberSkipped());

        UnitTestCaseEvent[] events = singleTestCase(suite).getUnitTestCaseEvents();
        assertEquals(2, events.length);
        assertEquals(Outcome.ERROR, events[0].getOutcome());
        assertEquals("Attempt to divide by zero.", events[0].getMessage());
        assertEquals(Outcome.ERROR, events[1].getOutcome());
        assertEquals("skip() is only allowed in test procedures and setUpSuite", events[1].getMessage());
    }

    /**
     * The events of a test case can take more than 32767 bytes, e.g. with many
     * log messages. Up to version 6 the library wrote their length into the
     * <code>int(5)</code> field <code>lenEntry</code> and ended with MCH1210;
     * since version 7 the field is <code>reserved_0</code> and always 0. The
     * parser follows the offsets only, also behind a test case of more than 64
     * KiB.
     */
    @Test
    public void testTestCaseLongerThan64KiB() {

        int numberLogEvents = 400;
        TestCase bigTestCase = new TestCase("TEST_MANY_LOGS", 'S').assertions(1);
        for (int i = 1; i <= numberLogEvents; i++) {
            bigTestCase.event(Event.logInfo("Log message " + i + " of a test case with very many log messages")
                .callStack(testProcedure("TEST_MANY_LOGS", String.valueOf(i))));
        }
        bigTestCase.event(Event.success("assert").callStack(testProcedure("TEST_MANY_LOGS", "9000")));

        byte[] bytes = UserSpaceBuilder.version(7).testCase(bigTestCase)
            .testCase(new TestCase("TEST_NEXT", 'S').assertions(1).event(Event.success("assert").callStack(testProcedure("TEST_NEXT", "10"))))
            .build();
        assertTrue("The events of the first test case must take more than 64 KiB.", bytes.length > 65536);

        UnitTestSuite suite = parse(bytes);
        assertEquals(2, suite.getNumberAssertions());

        UnitTestCase[] testCases = suite.getUnitTestCases();
        assertEquals(2, testCases.length);

        UnitTestCaseEvent[] events = testCases[0].getUnitTestCaseEvents();
        assertEquals(numberLogEvents + 1, events.length);
        assertLogEvent(events[0], LogLevel.INFO, "logInfo", "Log message 1 of a test case with very many log messages", 1);
        assertLogEvent(events[numberLogEvents - 1], LogLevel.INFO, "logInfo",
            "Log message " + numberLogEvents + " of a test case with very many log messages", numberLogEvents);
        assertEvent(events[numberLogEvents], Outcome.SUCCESS, "assert", 9000);

        assertEquals("TEST_NEXT", testCases[1].getProcedure());
        assertEvent(singleEvent(testCases[1]), Outcome.SUCCESS, "assert", 10);
    }

    @Test
    public void testUnknownTestCaseOutcome() {

        byte[] bytes = UserSpaceBuilder.version(7).testCase(new TestCase("TEST_Z", 'Z')).build();

        assertInvalidValue(bytes, "Z", "tmpl_testCase_v6.outcome", "TEST_Z");
    }

    @Test
    public void testLogOutcomeOfTestCase() {

        byte[] bytes = UserSpaceBuilder.version(7).testCase(new TestCase("TEST_L", 'L')).build();

        assertInvalidValue(bytes, "L", "tmpl_testCase_v6.outcome", "TEST_L");
    }

    @Test
    public void testUnknownEventOutcome() {

        byte[] bytes = UserSpaceBuilder.version(7)
            .testCase(new TestCase("TEST_X", 'S').event(Event.raw('X', "assert").callStack(testProcedure("TEST_X", "10")))).build();

        assertInvalidValue(bytes, "X", "tmpl_testCaseEvent_v6.outcome", "TEST_X");
    }

    @Test
    public void testUnknownLogLevel() {

        for (char logLevel : new char[] { 'X', ' ' }) {
            byte[] bytes = UserSpaceBuilder.version(7)
                .testCase(
                    new TestCase("TEST_LEVEL", 'S').event(Event.logInfo("Message").reserved2(logLevel).callStack(testProcedure("TEST_LEVEL", "10"))))
                .build();

            assertInvalidValue(bytes, String.valueOf(logLevel), "tmpl_testCaseEvent_v6.logLevel", "TEST_LEVEL");
        }
    }

    /**
     * The plug-in counts the skipped test cases itself, like errors and
     * failures, and checks <code>numSkipped</code> of the header only with an
     * assertion.
     */
    @Test
    public void testNumberSkippedOfHeaderDiffers() {

        assertTrue("The test must run with -ea.", UnitTestResultParser.class.desiredAssertionStatus());

        byte[] bytes = UserSpaceBuilder.version(7).numberSkipped(2)
            .testCase(new TestCase("TEST_SKIP", 'K').event(Event.skip("Skipped").callStack(testProcedure("TEST_SKIP", "10")))).build();

        AssertionError error = null;
        try {
            parse(bytes);
        } catch (AssertionError e) {
            error = e;
        }

        assertNotNull("The assertion on the number of skipped test cases must fail.", error);
        assertEquals("Number of skipped test cases does not match", error.getMessage());
    }

    private void assertInvalidValue(byte[] aBytes, String aValue, String aField, String aTestCase) {
        try {
            parse(aBytes);
            fail("Value '" + aValue + "' of " + aField + " must be rejected.");
        } catch (InvalidUserSpaceException e) {
            assertEquals(aValue, e.getValue());
            assertEquals(aField, e.getField());
            assertEquals(aTestCase, e.getTestCase());
            assertEquals(aValue, new String(aBytes, e.getOffset(), 1, EBCDIC));
            assertTrue(e.getMessage(), e.getMessage().contains("'" + aValue + "'"));
            assertTrue(e.getMessage(), e.getMessage().contains(aField));
            assertTrue(e.getMessage(), e.getMessage().contains(aTestCase));
        }
    }

    private static void assertLogEvent(UnitTestCaseEvent anEvent, LogLevel aLogLevel, String anAssertProcedure, String aMessage,
        int aStatementNumber) {
        assertEvent(anEvent, Outcome.LOG, anAssertProcedure, aStatementNumber);
        assertTrue(anEvent.isLogEvent());
        assertFalse(anEvent.isSkipped());
        assertEquals(aLogLevel, anEvent.getLogLevel());
        assertEquals(aMessage, anEvent.getMessage());
    }
}
