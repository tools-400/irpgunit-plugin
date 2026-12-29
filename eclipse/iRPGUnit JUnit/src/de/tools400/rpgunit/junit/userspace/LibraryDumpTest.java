/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.junit.userspace;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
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
 * Checks the plug-in against user spaces, that the library wrote: version 7 for
 * the fixtures <code>TESTPGM28</code> to <code>TESTPGM33</code> and
 * <code>LOGMANY</code>, and version 6 of the library 6.0.15.r for
 * <code>TESTPGM23</code>. The files are in <code>testdata/userspace</code> of
 * this project, <code>dump-tools/README.md</code> says how to make them. They
 * are not committed (decision of the user, 2026-12-20, confirmed 2026-12-28):
 * without them the tests are skipped.
 * <p>
 * Besides the parser, the builder of the other tests is compared with the
 * library field by field ({@link UserSpaceFields}), so that a misunderstanding
 * of the layout, that builder and parser share, shows up here.
 */
public class LibraryDumpTest {

    private static final File FOLDER = new File("testdata/userspace");

    private static final char NONE = '\u0000';

    /**
     * Libraries of the test suite and of its source file in the dump of
     * {@link #testBuilderWritesTheLayoutOfTheLibrary()}, for {@link #line}.
     */
    private String suiteLibrary;
    private String sourceLibrary;

    @Before
    public void setUp() {
        assumeTrue("Dumps of the library in " + FOLDER.getAbsolutePath(), FOLDER.isDirectory());
    }

    /**
     * Every dump has the version of its name and can be read; the parser checks
     * the number of assertions and of skipped test cases with assertions (the
     * launch runs with <code>-ea</code>).
     */
    @Test
    public void testAllDumps() throws Exception {

        String[] names = UserSpaceFile.listNames(FOLDER);
        assertTrue("Dumps in " + FOLDER.getAbsolutePath(), names.length >= 10);

        for (String name : names) {
            UserSpaceFile file = UserSpaceFile.read(FOLDER, name);
            assertEquals(name, name.substring(name.lastIndexOf("_v") + 2), String.valueOf(file.getBytes()[7]));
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
            assertMisplacedSkip(events[0], "setUp", 3700);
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
        assertMisplacedSkip(events[0], "tearDown", 3800);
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
        assertMisplacedSkip(events[1], "tearDown", 3700);

        events = testCase(suite, "test_failure").getUnitTestCaseEvents();
        assertEquals(2, events.length);
        assertEvent(events[0], Outcome.FAILURE, "assert", "Failure", 7000);
        assertMisplacedSkip(events[1], "tearDown", 3700);

        events = testCase(suite, "test_success").getUnitTestCaseEvents();
        assertEquals(1, events.length);
        assertMisplacedSkip(events[0], "tearDown", 3700);

        events = testCase(suite, "tearDownSuite").getUnitTestCaseEvents();
        assertEquals(1, events.length);
        assertMisplacedSkip(events[0], "tearDownSuite", 4800);
    }

    @Test
    public void testCobol() throws Exception {

        UnitTestSuite suite = parse("TESTPGM32_v7");
        // the library does not count the procedures _reset of Cobol
        assertCounters(suite, 2, 1, 0, 0, 1);
        assertEquals(2, suite.getNumberTestCases());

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
     * A test case with more than 64 KiB of log messages, followed by a second
     * one.
     */
    @Test
    public void testManyLogMessages() throws Exception {

        UnitTestSuite suite = parse("LOGMANY_v7");
        assertCounters(suite, 2, 0, 0, 0, 0);

        UnitTestCase manyLogs = testCase(suite, "test_manyLogs");
        assertEquals(Outcome.SUCCESS, manyLogs.getOutcome());
        UnitTestCaseEvent[] events = manyLogs.getUnitTestCaseEvents();
        assertEquals(700, events.length);
        for (int i = 0; i < events.length; i++) {
            assertLog(events[i], LogLevel.INFO, "logInfo", "Log message " + (i + 1) + " of test_manyLogs, written in a loop", 16);
            assertCallStack(events[i], "test_manyLogs");
        }

        UnitTestCase nextTestCase = testCase(suite, "test_nextTestCase");
        assertEquals(Outcome.SUCCESS, nextTestCase.getOutcome());
        events = nextTestCase.getUnitTestCaseEvents();
        assertEquals(1, events.length);
        assertLog(events[0], LogLevel.INFO, "logInfo", "Log message of the next test case", 25);
        assertCallStack(events[0], "test_nextTestCase");
    }

    /**
     * A test suite compiled from a stream file: the library writes the path of
     * the source behind the header and behind every call stack entry. The
     * folder of the source is the one of the dump.
     */
    @Test
    public void testSourceStreamFile() throws Exception {

        UserSpaceFile file = UserSpaceFile.read(FOLDER, "LOGMANY_v7");
        UnitTestSuite suite = file.parse(file.createServiceProgram());
        String path = suite.getServiceProgram().getSourceStreamFile();
        assertNotNull(path);
        assertTrue(path, path.endsWith("/logmany.rpgle"));

        // the paths in the user space: the header and one entry per event
        int numberPaths = 0;
        for (String field : UserSpaceFields.of(file.getBytes(), file.getCcsid())) {
            if (field.contains("srcStmf=")) {
                assertTrue(field, field.endsWith("srcStmf=" + path));
                numberPaths++;
            }
        }
        assertEquals(702, numberPaths);

        for (UnitTestCase testCase : suite.getUnitTestCases()) {
            for (UnitTestCaseEvent event : testCase.getUnitTestCaseEvents()) {
                // null only for an entry with a stream file
                assertNull(event.getCallStack().get(0).getSourceFile());
            }
        }
    }

    /**
     * Version 6 of the library 6.0.15.r: <code>lenEntry</code> holds the length
     * of the entries, and the later <code>numSkipped</code> of the header is
     * blank.
     */
    @Test
    public void testOldLibrary() throws Exception {

        UnitTestSuite suite = parse("TESTPGM23-OLD_v6");
        assertCounters(suite, 4, 6, 2, 0, 0);

        UnitTestCase failure = testCase(suite, "testFailure");
        assertEquals(Outcome.FAILURE, failure.getOutcome());
        UnitTestCaseEvent[] events = failure.getUnitTestCaseEvents();
        assertEquals(1, events.length);
        assertEvent(events[0], Outcome.FAILURE, "assertEqual_string", "Expected 'Donald Duck', but was 'Dagobert Duck'.", 4400);
        assertCallStack(events[0], "testFailure");
        assertEquals("Donald Duck", events[0].getExpected().getValue());
        assertEquals("Dagobert Duck", events[0].getActual().getValue());

        UnitTestCase runtimeError = testCase(suite, "testRuntimeError");
        assertEquals(Outcome.FAILURE, runtimeError.getOutcome());
        events = runtimeError.getUnitTestCaseEvents();
        assertEquals(1, events.length);
        assertEvent(events[0], Outcome.FAILURE, "assertEqual_string", "Expected 'Daisy Duck', but was 'Gustav Gans'.", 6600);

        // a failure, that the test case monitored
        UnitTestCase success = testCase(suite, "testSuccess");
        assertEquals(Outcome.SUCCESS, success.getOutcome());
        events = success.getUnitTestCaseEvents();
        assertEquals(1, events.length);
        assertEvent(events[0], Outcome.FAILURE, "assert", "Expected a failed assertion.", 9600);

        UnitTestCase withoutAssertion = testCase(suite, "testWithoutAssertion");
        assertEquals(Outcome.SUCCESS, withoutAssertion.getOutcome());
        assertEquals(0, withoutAssertion.getUnitTestCaseEvents().length);
    }

    /**
     * The builder writes the same fields as the library. Offsets and the
     * execution times are not compared ({@link UserSpaceFields}). The libraries
     * are those of the dump, so that the fixture can be compiled into any
     * library.
     */
    @Test
    public void testBuilderWritesTheLayoutOfTheLibrary() throws Exception {

        UserSpaceFile dump = UserSpaceFile.read(FOLDER, "TESTPGM28-CONTINUE_v7");
        List<String> dumpFields = UserSpaceFields.of(dump.getBytes(), dump.getCcsid());
        suiteLibrary = library(dumpFields, "testSuite");
        sourceLibrary = library(dumpFields, "qSrcMbr");

        byte[] built = UserSpaceBuilder.version(7).testSuite(suiteLibrary, "TESTPGM28").sourceMember("QTESTCASES", sourceLibrary, "TESTPGM28")
            .testCase(new TestCase("test_failureBeforeSkip", 'F').assertions(1)
                .event(Event.logInfo("Before the failure").callStack(line("test_failureBeforeSkip", "6300")))
                .event(Event.failure("assert", "Failure before skip").reserved2(NONE).callStack(line("test_failureBeforeSkip", "6400"))
                    .expected(noValue()).actual(noValue()))
                .event(Event.skip("Skipped after a failure").callStack(line("test_failureBeforeSkip", "6500"))))
            .testCase(new TestCase("test_skip", 'K').event(Event.logDebug("Debug message").callStack(line("test_skip", "3700")))
                .event(Event.logInfo("Checking the precondition").callStack(line("test_skip", "3800")))
                .event(Event.logWarning("Warning message").callStack(line("test_skip", "3900")))
                .event(Event.skip("This test has been skipped on purpose").callStack(line("test_skip", "4000"))))
            .testCase(
                new TestCase("test_skipInMonitor", 'K').event(Event.skip("Skipped inside monitor").callStack(line("test_skipInMonitor", "7700"))))
            .testCase(new TestCase("test_skipNoMessage", 'K').event(Event.skip(null).callStack(line("test_skipNoMessage", "5200"))))
            .testCase(new TestCase("test_successWithLogs", 'S').assertions(1)
                .event(Event.logDebug("x = 1").callStack(line("test_successWithLogs", "9200")))
                .event(Event.success("assert").reserved2(NONE).callStack(line("test_successWithLogs", "9300")).expected(noValue()).actual(noValue()))
                .event(Event.logWarning("Test data incomplete, using defaults").callStack(line("test_successWithLogs", "9400"))))
            .build();

        assertSameFields(dumpFields, UserSpaceFields.of(built, UserSpaceBuilder.CCSID));
    }

    /**
     * Compares field by field and names the first field that differs.
     */
    private static void assertSameFields(List<String> anExpectedFields, List<String> anActualFields) {
        for (int i = 0; i < Math.min(anExpectedFields.size(), anActualFields.size()); i++) {
            assertEquals("Field " + i, anExpectedFields.get(i), anActualFields.get(i));
        }
        assertEquals("Number of fields", anExpectedFields.size(), anActualFields.size());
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
     * and <code>setUpSuite</code>. Its sender and its receiver, whose statement
     * the result view shows, are the procedure that called <code>skip()</code>.
     */
    private static void assertMisplacedSkip(UnitTestCaseEvent anEvent, String aProcedure, int aStatementNumber) {
        assertEvent(anEvent, Outcome.ERROR, "", "skip() is only allowed in test procedures and setUpSuite", aStatementNumber);
        assertEquals(aProcedure, anEvent.getMessageReceiver().getProcedure());
        assertEquals(aProcedure, anEvent.getMessageSender().getProcedure());
        assertEquals(String.valueOf(aStatementNumber), anEvent.getMessageSender().getStatementNumberText());
    }

    private static void assertLog(UnitTestCaseEvent anEvent, LogLevel aLogLevel, String anAssertProcedure, String aMessage, int aStatementNumber) {
        assertEquals(Outcome.LOG, anEvent.getOutcome());
        assertEquals(aLogLevel, anEvent.getLogLevel());
        assertEquals(anAssertProcedure, anEvent.getAssertProcName());
        assertEquals(aMessage, anEvent.getMessage());
        assertEquals(aStatementNumber, anEvent.getStatementNumber());
    }

    /**
     * The call stack ends at the test procedure, which the library wrote as the
     * only entry.
     */
    private static void assertCallStack(UnitTestCaseEvent anEvent, String aProcedure) {
        assertEquals(1, anEvent.getCallStack().size());
        assertEquals(aProcedure, anEvent.getCallStack().get(0).getProcedure());
    }

    /**
     * Returns the library of a field of the header, that holds a name of 10
     * characters followed by its library: the test suite or the source file.
     */
    private static String library(List<String> aFields, String aName) {
        String prefix = aName + "=";
        for (String field : aFields) {
            if (field.startsWith(prefix)) {
                return field.substring(prefix.length() + 10, prefix.length() + 20).trim();
            }
        }
        throw new AssertionError("No field " + aName);
    }

    /**
     * Returns a call stack entry of <code>TESTPGM28</code> in the libraries of
     * the dump.
     */
    private CallStackEntry line(String aProcedure, String aStatementNumber) {
        return new CallStackEntry("TESTPGM28", suiteLibrary, "TESTPGM28", suiteLibrary, aProcedure, aStatementNumber).sourceMember("QTESTCASES",
            sourceLibrary, "TESTPGM28");
    }

    private static LogValue noValue() {
        return new LogValue("", "*N", 0, NONE);
    }
}
