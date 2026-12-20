/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.junit.userspace;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;
import static org.junit.Assume.assumeTrue;

import java.io.File;
import java.util.List;

import org.junit.Before;
import org.junit.Test;

import de.tools400.rpgunit.core.jobs.ibmi.userspace.UserSpaceFile;
import de.tools400.rpgunit.core.model.local.LogLevel;
import de.tools400.rpgunit.core.model.local.Outcome;
import de.tools400.rpgunit.core.model.local.UnitTestCase;
import de.tools400.rpgunit.core.model.local.UnitTestCaseEvent;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.CallStackEntry;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.Event;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.LogValue;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.TestCase;

/**
 * Checks the plug-in against user spaces of version 7, that the library wrote
 * for the fixtures <code>TESTPGM28</code> to <code>TESTPGM33</code> (SPEC.md of
 * issue 25, section 8; CCSID 1141). The files are in
 * <code>testdata/userspace</code> of this project. They are not committed
 * (decision of the user, 2026-12-20): without them the tests are skipped.
 * <p>
 * Besides the parser, the builder of the other tests is compared with the
 * library field by field ({@link UserSpaceFields}), so that a misunderstanding
 * of the layout, that builder and parser share, shows up here.
 */
public class LibraryDumpTest {

    private static final File FOLDER = new File("testdata/userspace");

    private static final char NONE = '\u0000';

    @Before
    public void setUp() {
        assumeTrue("Dumps of the library in " + FOLDER.getAbsolutePath(), FOLDER.isDirectory());
    }

    /**
     * Every dump can be read; the parser checks the number of assertions and of
     * skipped test cases with assertions (the launch runs with
     * <code>-ea</code>).
     */
    @Test
    public void testAllDumps() throws Exception {

        String[] names = UserSpaceFile.listNames(FOLDER);
        assertTrue("Dumps of version 7 in " + FOLDER.getAbsolutePath(), names.length >= 8);

        for (String name : names) {
            UserSpaceFile file = UserSpaceFile.read(FOLDER, name);
            assertEquals(name, 7, file.getBytes()[7]);
            UnitTestSuite suite = file.parse(file.createServiceProgram());
            assertTrue(name, suite.getUnitTestCases().length > 0);
        }
    }

    /**
     * <code>ONFAILURE(*ABORT)</code>, the default: a test case ends at its
     * failure, so that the <code>skip()</code> after it does not run, and
     * successful assertions are not written.
     */
    @Test
    public void testSkipAndLogWithOnFailureAbort() throws Exception {

        UnitTestSuite suite = parse("TESTPGM28_v7");
        assertCounters(suite, 5, 2, 1, 0, 3);

        UnitTestCase failure = testCase(suite, "test_failureBeforeSkip");
        assertEquals(Outcome.FAILURE, failure.getOutcome());
        UnitTestCaseEvent[] events = failure.getUnitTestCaseEvents();
        assertEquals(2, events.length);
        assertLog(events[0], LogLevel.INFO, "logInfo", "Before the failure", 6300);
        assertEvent(events[1], Outcome.FAILURE, "assert", "Failure before skip", 6400);

        UnitTestCase skip = testCase(suite, "test_skip");
        assertEquals(Outcome.SKIPPED, skip.getOutcome());
        events = skip.getUnitTestCaseEvents();
        assertEquals(4, events.length);
        assertLog(events[0], LogLevel.DEBUG, "logDebug", "Debug message", 3700);
        assertEvent(events[3], Outcome.SKIPPED, "skip", "This test has been skipped on purpose", 4000);

        assertEquals(Outcome.SKIPPED, testCase(suite, "test_skipInMonitor").getOutcome());
        assertEquals(Outcome.SKIPPED, testCase(suite, "test_skipNoMessage").getOutcome());

        UnitTestCase success = testCase(suite, "test_successWithLogs");
        assertEquals(Outcome.SUCCESS, success.getOutcome());
        events = success.getUnitTestCaseEvents();
        assertEquals(2, events.length);
        assertLog(events[0], LogLevel.DEBUG, "logDebug", "x = 1", 9200);
        assertLog(events[1], LogLevel.WARNING, "logWarning", "Test data incomplete, using defaults", 9400);
    }

    @Test
    public void testSkipAndLogWithOnFailureContinue() throws Exception {

        UnitTestSuite suite = parse("TESTPGM28-CONTINUE_v7");
        assertCounters(suite, 5, 2, 1, 0, 3);

        UnitTestCase failure = testCase(suite, "test_failureBeforeSkip");
        assertEquals(Outcome.FAILURE, failure.getOutcome());
        UnitTestCaseEvent[] events = failure.getUnitTestCaseEvents();
        assertEquals(3, events.length);
        assertLog(events[0], LogLevel.INFO, "logInfo", "Before the failure", 6300);
        assertEvent(events[1], Outcome.FAILURE, "assert", "Failure before skip", 6400);
        assertEvent(events[2], Outcome.SKIPPED, "skip", "Skipped after a failure", 6500);

        UnitTestCase skip = testCase(suite, "test_skip");
        assertEquals(Outcome.SKIPPED, skip.getOutcome());
        assertEquals("This test has been skipped on purpose", skip.getSkipMessage());
        assertEquals(4000, skip.getStatementNumber());
        events = skip.getUnitTestCaseEvents();
        assertEquals(4, events.length);
        assertLog(events[0], LogLevel.DEBUG, "logDebug", "Debug message", 3700);
        assertLog(events[1], LogLevel.INFO, "logInfo", "Checking the precondition", 3800);
        assertLog(events[2], LogLevel.WARNING, "logWarning", "Warning message", 3900);
        assertEvent(events[3], Outcome.SKIPPED, "skip", "This test has been skipped on purpose", 4000);

        assertEquals("Skipped inside monitor", testCase(suite, "test_skipInMonitor").getSkipMessage());
        assertEquals("", testCase(suite, "test_skipNoMessage").getSkipMessage());

        UnitTestCase success = testCase(suite, "test_successWithLogs");
        assertEquals(Outcome.SUCCESS, success.getOutcome());
        events = success.getUnitTestCaseEvents();
        assertEquals(3, events.length);
        assertLog(events[0], LogLevel.DEBUG, "logDebug", "x = 1", 9200);
        assertEvent(events[1], Outcome.SUCCESS, "assert", "", 9300);
        assertLog(events[2], LogLevel.WARNING, "logWarning", "Test data incomplete, using defaults", 9400);
    }

    /**
     * <code>LOGLEVEL(*INFO)</code>: no debug messages.
     */
    @Test
    public void testLogLevelInfo() throws Exception {

        UnitTestSuite suite = parse("TESTPGM28-INFO_v7");
        assertCounters(suite, 5, 2, 1, 0, 3);

        for (UnitTestCase testCase : suite.getUnitTestCases()) {
            for (UnitTestCaseEvent event : testCase.getUnitTestCaseEvents()) {
                assertTrue(testCase.getProcedure(), event.getLogLevel() != LogLevel.DEBUG);
            }
        }

        UnitTestCaseEvent[] events = testCase(suite, "test_skip").getUnitTestCaseEvents();
        assertEquals(3, events.length);
        assertLog(events[0], LogLevel.INFO, "logInfo", "Checking the precondition", 3800);
        assertLog(events[1], LogLevel.WARNING, "logWarning", "Warning message", 3900);
        assertEvent(events[2], Outcome.SKIPPED, "skip", "This test has been skipped on purpose", 4000);
    }

    /**
     * <code>skip()</code> in <code>setUpSuite</code> skips all test cases; log
     * messages of <code>setUpSuite</code> come at the first test case, those of
     * <code>tearDownSuite</code> at the last one.
     */
    @Test
    public void testSkipInSetUpSuite() throws Exception {

        UnitTestSuite suite = parse("TESTPGM29_v7");
        assertCounters(suite, 2, 0, 0, 0, 2);
        assertEquals(Outcome.SKIPPED, suite.getOutcome());

        UnitTestCaseEvent[] events = testCase(suite, "test_one").getUnitTestCaseEvents();
        assertEquals(2, events.length);
        assertLog(events[0], LogLevel.INFO, "logInfo", "Log message of setUpSuite", 3700);
        assertEvent(events[1], Outcome.SKIPPED, "skip", "Test suite skipped in setUpSuite", 3800);
        assertEquals("setUpSuite", events[1].getCallStack().get(0).getProcedure());

        events = testCase(suite, "test_two").getUnitTestCaseEvents();
        assertEquals(2, events.length);
        assertEvent(events[0], Outcome.SKIPPED, "skip", "Test suite skipped in setUpSuite", 3800);
        assertLog(events[1], LogLevel.INFO, "logInfo", "Log message of tearDownSuite", 4900);
    }

    /**
     * <code>skip()</code> in <code>setUp</code> is an error of every test case.
     */
    @Test
    public void testSkipInSetUp() throws Exception {

        UnitTestSuite suite = parse("TESTPGM30_v7");
        assertCounters(suite, 2, 0, 0, 2, 0);

        for (String procedure : new String[] { "test_one", "test_two" }) {
            UnitTestCase testCase = testCase(suite, procedure);
            assertEquals(procedure, Outcome.ERROR, testCase.getOutcome());
            UnitTestCaseEvent[] events = testCase.getUnitTestCaseEvents();
            assertEquals(procedure, 1, events.length);
            assertMisplacedSkip(events[0], "setUp", "3700");
        }
    }

    /**
     * <code>skip()</code> in <code>tearDown</code> is an error of the test
     * case, also after a successful assertion.
     */
    @Test
    public void testSkipInTearDown() throws Exception {

        UnitTestSuite suite = parse("TESTPGM33_v7");
        assertCounters(suite, 1, 1, 0, 1, 0);

        UnitTestCase testCase = testCase(suite, "test_one");
        assertEquals(Outcome.ERROR, testCase.getOutcome());
        UnitTestCaseEvent[] events = testCase.getUnitTestCaseEvents();
        assertEquals(1, events.length);
        assertMisplacedSkip(events[0], "tearDown", "3800");
    }

    /**
     * <code>skip()</code> in <code>tearDown</code> and
     * <code>tearDownSuite</code> is an error; a test case can then have two
     * error events.
     */
    @Test
    public void testMisplacedSkip() throws Exception {

        UnitTestSuite suite = parse("TESTPGM31_v7");
        assertCounters(suite, 3, 2, 0, 4, 0);

        UnitTestCaseEvent[] events = testCase(suite, "test_runtimeError").getUnitTestCaseEvents();
        assertEquals(2, events.length);
        assertEquals(Outcome.ERROR, events[0].getOutcome());
        assertEquals(8400, events[0].getStatementNumber());
        assertMisplacedSkip(events[1], "tearDown", "3700");

        events = testCase(suite, "test_failure").getUnitTestCaseEvents();
        assertEquals(2, events.length);
        assertEvent(events[0], Outcome.FAILURE, "assert", "Failure", 7000);
        assertMisplacedSkip(events[1], "tearDown", "3700");

        events = testCase(suite, "test_success").getUnitTestCaseEvents();
        assertEquals(1, events.length);
        assertMisplacedSkip(events[0], "tearDown", "3700");

        events = testCase(suite, "tearDownSuite").getUnitTestCaseEvents();
        assertEquals(1, events.length);
        assertMisplacedSkip(events[0], "tearDownSuite", "4800");
    }

    @Test
    public void testCobol() throws Exception {

        UnitTestSuite suite = parse("TESTPGM32_v7");
        assertEquals(1, suite.getNumberSkipped());

        UnitTestCaseEvent[] events = testCase(suite, "TEST_LOG").getUnitTestCaseEvents();
        assertEquals(2, events.length);
        assertLog(events[0], LogLevel.DEBUG, "logDebug", "Debug message", 16);
        assertLog(events[1], LogLevel.WARNING, "logWarning", "Warning message", 18);

        UnitTestCase skip = testCase(suite, "TEST_SKIP");
        assertEquals(Outcome.SKIPPED, skip.getOutcome());
        assertEquals("Skipped in Cobol", skip.getSkipMessage());
        assertEquals(17, skip.getStatementNumber());
    }

    /**
     * The builder writes the same fields as the library. Offsets,
     * <code>reserved_0</code> and the execution times are not compared
     * ({@link UserSpaceFields}).
     */
    @Test
    public void testBuilderWritesTheLayoutOfTheLibrary() throws Exception {

        UserSpaceFile dump = UserSpaceFile.read(FOLDER, "TESTPGM28-CONTINUE_v7");

        byte[] built = UserSpaceBuilder.version(7).testSuite("MYLIB", "TESTPGM28").sourceMember("QTESTCASES", "RPGUNITDVP", "TESTPGM28")
            .testCase(new TestCase("test_failureBeforeSkip", 'F').seqNbr(1).assertions(1)
                .event(Event.logInfo("Before the failure").callStack(line("test_failureBeforeSkip", "6300")))
                .event(Event.failure("assert", "Failure before skip").reserved2(NONE).callStack(line("test_failureBeforeSkip", "6400"))
                    .expected(noValue()).actual(noValue()))
                .event(Event.skip("Skipped after a failure").callStack(line("test_failureBeforeSkip", "6500"))))
            .testCase(new TestCase("test_skip", 'K').seqNbr(2).event(Event.logDebug("Debug message").callStack(line("test_skip", "3700")))
                .event(Event.logInfo("Checking the precondition").callStack(line("test_skip", "3800")))
                .event(Event.logWarning("Warning message").callStack(line("test_skip", "3900")))
                .event(Event.skip("This test has been skipped on purpose").callStack(line("test_skip", "4000"))))
            .testCase(new TestCase("test_skipInMonitor", 'K').seqNbr(3)
                .event(Event.skip("Skipped inside monitor").callStack(line("test_skipInMonitor", "7700"))))
            .testCase(new TestCase("test_skipNoMessage", 'K').seqNbr(4).event(Event.skip(null).callStack(line("test_skipNoMessage", "5200"))))
            .testCase(new TestCase("test_successWithLogs", 'S').seqNbr(5).assertions(1)
                .event(Event.logDebug("x = 1").callStack(line("test_successWithLogs", "9200"))).event(Event.success("assert").reserved2(NONE)
                    .callStack(line("test_successWithLogs", "9300")).expected(noValue()).actual(noValue()))
                .event(Event.logWarning("Test data incomplete, using defaults").callStack(line("test_successWithLogs", "9400"))))
            .build();

        assertSameFields(UserSpaceFields.of(dump.getBytes(), dump.getCcsid()), UserSpaceFields.of(built, UserSpaceBuilder.CCSID));
    }

    /**
     * Compares field by field and names the first field that differs.
     */
    private static void assertSameFields(List<String> aLibraryFields, List<String> aBuilderFields) {
        for (int i = 0; i < Math.min(aLibraryFields.size(), aBuilderFields.size()); i++) {
            assertEquals("Field " + i + " (library, builder)", aLibraryFields.get(i), aBuilderFields.get(i));
        }
        assertEquals("Number of fields (library, builder)", aLibraryFields.size(), aBuilderFields.size());
    }

    private static UnitTestSuite parse(String aName) throws Exception {
        UserSpaceFile file = UserSpaceFile.read(FOLDER, aName);
        return file.parse(file.createServiceProgram());
    }

    private static UnitTestCase testCase(UnitTestSuite aSuite, String aProcedure) {
        for (UnitTestCase testCase : aSuite.getUnitTestCases()) {
            if (testCase.getProcedure().equals(aProcedure)) {
                return testCase;
            }
        }
        throw new AssertionError("No test case " + aProcedure);
    }

    private static void assertCounters(UnitTestSuite aSuite, int aRuns, int anAssertions, int aFailures, int anErrors, int aSkipped) {
        assertEquals("runs", aRuns, aSuite.getRuns());
        assertEquals("assertions", anAssertions, aSuite.getNumberAssertions());
        assertEquals("failures", aFailures, aSuite.getNumberFailures());
        assertEquals("errors", anErrors, aSuite.getNumberErrors());
        assertEquals("skipped", aSkipped, aSuite.getNumberSkipped());
    }

    private static void assertEvent(UnitTestCaseEvent anEvent, Outcome anOutcome, String anAssertProcedure, String aMessage, int aStatementNumber) {
        assertEquals(anOutcome, anEvent.getOutcome());
        assertEquals(anAssertProcedure, anEvent.getAssertProcName());
        assertEquals(aMessage, anEvent.getMessage());
        assertEquals(aStatementNumber, anEvent.getStatementNumber());
        assertNull(anEvent.getLogLevel());
    }

    /**
     * Checks the error of a <code>skip()</code> outside of the test procedures
     * and <code>setUpSuite</code>. Its sender is the procedure that called
     * <code>skip()</code>. The statement of the receiver, that the result view
     * shows, is not checked: the library still names its own procedure there
     * (statement 70100 of <code>RUPGMRMT</code>), and NOTES-from-plugin.md asks
     * it to name the caller of <code>skip()</code> instead.
     */
    private static void assertMisplacedSkip(UnitTestCaseEvent anEvent, String aProcedure, String aStatementNumber) {
        assertEquals(Outcome.ERROR, anEvent.getOutcome());
        assertEquals("skip() is only allowed in test procedures and setUpSuite", anEvent.getMessage());
        assertEquals(aProcedure, anEvent.getMessageSender().getProcedure());
        assertEquals(aStatementNumber, anEvent.getMessageSender().getStatementNumberText());
        assertNull(anEvent.getLogLevel());
    }

    private static void assertLog(UnitTestCaseEvent anEvent, LogLevel aLogLevel, String anAssertProcedure, String aMessage, int aStatementNumber) {
        assertEquals(Outcome.LOG, anEvent.getOutcome());
        assertEquals(aLogLevel, anEvent.getLogLevel());
        assertEquals(anAssertProcedure, anEvent.getAssertProcName());
        assertEquals(aMessage, anEvent.getMessage());
        assertEquals(aStatementNumber, anEvent.getStatementNumber());
    }

    private static CallStackEntry line(String aProcedure, String aStatementNumber) {
        return new CallStackEntry("TESTPGM28", "MYLIB", "TESTPGM28", "MYLIB", aProcedure, aStatementNumber).sourceMember("QTESTCASES", "RPGUNITDVP",
            "TESTPGM28");
    }

    private static LogValue noValue() {
        return new LogValue("", "*N", 0, NONE);
    }
}
