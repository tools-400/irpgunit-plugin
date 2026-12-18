/*******************************************************************************
 * Copyright (c) 2013-2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.junit.userspace;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;
import static org.junit.Assert.fail;

import java.nio.ByteBuffer;

import org.junit.Before;
import org.junit.Test;

import com.ibm.as400.access.CharConverter;

import de.tools400.rpgunit.core.exceptions.InvalidVersionException;
import de.tools400.rpgunit.core.extensions.view.IRPGUnitSpooledFile;
import de.tools400.rpgunit.core.jobs.ibmi.userspace.UnitTestResultParser;
import de.tools400.rpgunit.core.model.ibmi.I5Library;
import de.tools400.rpgunit.core.model.ibmi.I5ServiceProgram;
import de.tools400.rpgunit.core.model.local.Outcome;
import de.tools400.rpgunit.core.model.local.UnitTestCallStackEntry;
import de.tools400.rpgunit.core.model.local.UnitTestCase;
import de.tools400.rpgunit.core.model.local.UnitTestCaseEvent;
import de.tools400.rpgunit.core.model.local.UnitTestLogValue;
import de.tools400.rpgunit.core.model.local.UnitTestMessageReceiver;
import de.tools400.rpgunit.core.model.local.UnitTestMessageSender;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.CallStackEntry;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.Event;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.LogValue;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.MessageInfo;
import de.tools400.rpgunit.junit.userspace.UserSpaceBuilder.TestCase;

/**
 * Regression tests of {@link UnitTestResultParser} for the user space versions
 * 4 to 6, as the plug-in reads them before version 7 was added.
 */
public class UnitTestResultParserV6Test {

    private static final String CONNECTION_NAME = "MYCONNECTION";
    private UnitTestResultParser parser;

    @Before
    public void setUp() throws Exception {
        parser = new UnitTestResultParser(new CharConverter(UserSpaceBuilder.CCSID), CONNECTION_NAME);
    }

    @Test
    public void testSuccessfulTestCase() {

        byte[] bytes = UserSpaceBuilder.version(6).testCase(new TestCase("TEST_SUCCESS", 'S').assertions(1).executionTime(15)
            .event(Event.success("assertEqual").callStack(testProcedure("TEST_SUCCESS", "2100")))).build();

        UnitTestSuite suite = parse(bytes);

        assertEquals(1, suite.getRuns());
        assertEquals(1, suite.getNumberTestCases());
        assertEquals(1, suite.getNumberAssertions());
        assertEquals(0, suite.getNumberFailures());
        assertEquals(0, suite.getNumberErrors());
        assertTrue(suite.isSuccessful());
        assertEquals(bytes.length, suite.getUserSpaceSize());
        assertEquals("QTESTCASES", suite.getServiceProgram().getSourceFile());
        assertEquals("MYLIB", suite.getServiceProgram().getSourceLibrary());
        assertEquals("TESTSUITE", suite.getServiceProgram().getSourceMember());

        UnitTestCase testCase = singleTestCase(suite);
        assertEquals("TEST_SUCCESS", testCase.getProcedure());
        assertEquals(Outcome.SUCCESS, testCase.getOutcome());
        assertEquals(1, testCase.getAssertions());
        assertEquals(15, testCase.getExecutionTime());

        UnitTestCaseEvent event = singleEvent(testCase);
        assertEquals(Outcome.SUCCESS, event.getOutcome());
        assertEquals("assertEqual", event.getAssertProcName());
        assertEquals("", event.getMessage());
        assertNull(event.getMessageSender());
        assertNull(event.getMessageReceiver());
        assertNull(event.getExpected());
        assertNull(event.getActual());
        assertEquals(2100, event.getStatementNumber());
    }

    @Test
    public void testFailureWithCallStack() {

        byte[] bytes = UserSpaceBuilder.version(6).testCase(new TestCase("TEST_FAILURE", 'F').assertions(2)
            .event(Event.failure("assertEqual", "Expected 5, but was 6.").callStack(testProcedure("TEST_FAILURE", "3400"),
                new CallStackEntry("RUTESTCASE", "RPGUNIT", "ASSERT", "RPGUNIT", "assertEqual", "1160").sourceMember("QSRC", "RPGUNIT", "ASSERT"))))
            .build();

        UnitTestSuite suite = parse(bytes);

        assertEquals(1, suite.getNumberFailures());
        assertEquals(0, suite.getNumberErrors());
        assertTrue(suite.isFailure());
        assertFalse(suite.isSuccessful());

        UnitTestCase testCase = singleTestCase(suite);
        assertEquals(Outcome.FAILURE, testCase.getOutcome());

        UnitTestCaseEvent event = singleEvent(testCase);
        assertEquals(Outcome.FAILURE, event.getOutcome());
        assertEquals("assertEqual", event.getAssertProcName());
        assertEquals("Expected 5, but was 6.", event.getMessage());
        assertEquals(3400, event.getStatementNumber());

        assertEquals(2, event.getCallStack().size());
        UnitTestCallStackEntry first = event.getCallStack().get(0);
        assertEquals("TESTSUITE", first.getProgram());
        assertEquals("MYLIB", first.getProgramLibrary());
        assertEquals("TESTSUITE", first.getModule());
        assertEquals("MYLIB", first.getModuleLibrary());
        assertEquals("TEST_FAILURE", first.getProcedure());
        assertEquals("3400", first.getStatementNumberText());
        assertEquals("QTESTCASES", first.getSourceFile());
        assertEquals("MYLIB", first.getSourceLibrary());
        assertEquals("TESTSUITE", first.getSourceMember());

        UnitTestCallStackEntry second = event.getCallStack().get(1);
        assertEquals("assertEqual", second.getProcedure());
        assertEquals("ASSERT", second.getSourceMember());
    }

    @Test
    public void testErrorWithSenderAndReceiver() {

        byte[] bytes = UserSpaceBuilder.version(6)
            .testCase(new TestCase("TEST_ERROR", 'E').event(
                Event.error("Receiver value too small to hold result.").sender(new MessageInfo("QRNXIE", "QSYS", "QRNXIE", "QBUILD", "InqMsg", "7"))
                    .receiver(new MessageInfo("TESTSUITE", "MYLIB", "TESTSUITE", "MYLIB", "TEST_ERROR", "4500"))))
            .build();

        UnitTestSuite suite = parse(bytes);

        assertEquals(0, suite.getNumberFailures());
        assertEquals(1, suite.getNumberErrors());
        assertTrue(suite.isError());

        UnitTestCaseEvent event = singleEvent(singleTestCase(suite));
        assertEquals(Outcome.ERROR, event.getOutcome());
        assertEquals("", event.getAssertProcName());
        assertEquals("Receiver value too small to hold result.", event.getMessage());
        assertEquals(4500, event.getStatementNumber());
        assertEquals("4500", event.getStatementNumberText());
        assertTrue(event.getCallStack().isEmpty());

        UnitTestMessageSender sender = event.getMessageSender();
        assertEquals("QRNXIE", sender.getProgram());
        assertEquals("QSYS", sender.getProgramLibrary());
        assertEquals("QRNXIE", sender.getModule());
        assertEquals("QBUILD", sender.getModuleLibrary());
        assertEquals("InqMsg", sender.getProcedure());
        assertEquals("7", sender.getStatementNumberText());

        UnitTestMessageReceiver receiver = event.getMessageReceiver();
        assertEquals("TESTSUITE", receiver.getProgram());
        assertEquals("TEST_ERROR", receiver.getProcedure());
        assertEquals("4500", receiver.getStatementNumberText());
    }

    @Test
    public void testEventsOfOnFailureContinueInOrder() {

        byte[] bytes = UserSpaceBuilder.version(6)
            .testCase(
                new TestCase("TEST_CONTINUE", 'F').assertions(3).event(Event.success("assertTrue").callStack(testProcedure("TEST_CONTINUE", "1000")))
                    .event(Event.failure("assertEqual", "Expected 1, but was 2.").callStack(testProcedure("TEST_CONTINUE", "1100")))
                    .event(Event.success("assertFalse").callStack(testProcedure("TEST_CONTINUE", "1200"))))
            .build();

        UnitTestCase testCase = singleTestCase(parse(bytes));
        assertEquals(Outcome.FAILURE, testCase.getOutcome());
        assertEquals(3, testCase.getAssertions());

        UnitTestCaseEvent[] events = testCase.getUnitTestCaseEvents();
        assertEquals(3, events.length);
        assertEvent(events[0], Outcome.SUCCESS, "assertTrue", 1000);
        assertEvent(events[1], Outcome.FAILURE, "assertEqual", 1100);
        assertEquals("Expected 1, but was 2.", events[1].getMessage());
        assertEvent(events[2], Outcome.SUCCESS, "assertFalse", 1200);
    }

    @Test
    public void testSourceStreamFile() {

        byte[] bytes = UserSpaceBuilder.version(6).sourceStreamFile("/home/myuser/tests/testsuite.rpgle")
            .testCase(new TestCase("TEST_STMF", 'F')
                .event(Event.failure("assert", "Failed.").callStack(new CallStackEntry("TESTSUITE", "MYLIB", "TESTSUITE", "MYLIB", "TEST_STMF", "12")
                    .sourceStreamFile("/home/myuser/tests/testsuite.rpgle"))))
            .build();

        UnitTestSuite suite = parse(bytes);
        assertEquals("/home/myuser/tests/testsuite.rpgle", suite.getServiceProgram().getSourceStreamFile());
        assertEquals("", suite.getServiceProgram().getSourceFile());
        assertEquals("", suite.getServiceProgram().getSourceMember());

        UnitTestCaseEvent event = singleEvent(singleTestCase(suite));
        assertEquals("Failed.", event.getMessage());
        assertEquals(12, event.getStatementNumber());

        UnitTestCallStackEntry entry = event.getCallStack().get(0);
        assertEquals("TEST_STMF", entry.getProcedure());
        assertNull(entry.getSourceFile());
        assertNull(entry.getSourceMember());
    }

    @Test
    public void testExpectedAndActualValues() {

        byte[] bytes = UserSpaceBuilder.version(6)
            .testCase(
                new TestCase("TEST_VALUES", 'F').event(Event.failure("assertEqual", "Values differ.").callStack(testProcedure("TEST_VALUES", "800"))
                    .expected(new LogValue("Hello", "CHAR(10)")).actual(new LogValue("World, this is a long", "VARCHAR(5000)", 5000, 'Y'))))
            .build();

        UnitTestCaseEvent event = singleEvent(singleTestCase(parse(bytes)));

        UnitTestLogValue expected = event.getExpected();
        assertEquals("Hello", expected.getValue());
        assertEquals("CHAR(10)", expected.getDataType());
        assertEquals(5, expected.getLength());
        assertEquals(5, expected.getOriginalLength());

        UnitTestLogValue actual = event.getActual();
        assertEquals("World, this is a long", actual.getValue());
        assertEquals("VARCHAR(5000)", actual.getDataType());
        assertEquals(21, actual.getLength());
        assertEquals(5000, actual.getOriginalLength());
    }

    /**
     * A new library writes a skipped test case for a client that requests
     * version 6 as a success event of <code>skip</code> with the message of
     * <code>skip()</code> (SPEC.md, section 5).
     */
    @Test
    public void testSkipOfNewLibraryForOldClient() {

        byte[] bytes = UserSpaceBuilder.version(6).testCase(new TestCase("TEST_SKIPPED", 'S')
            .event(Event.success("skip").message("Not available on this release.").callStack(testProcedure("TEST_SKIPPED", "1200")))).build();

        UnitTestSuite suite = parse(bytes);
        assertTrue(suite.isSuccessful());

        UnitTestCase testCase = singleTestCase(suite);
        assertEquals(Outcome.SUCCESS, testCase.getOutcome());
        assertEquals(0, testCase.getAssertions());

        UnitTestCaseEvent event = singleEvent(testCase);
        assertEvent(event, Outcome.SUCCESS, "skip", 1200);
        assertEquals("Not available on this release.", event.getMessage());
    }

    @Test
    public void testVersion5TestCase() {

        byte[] bytes = UserSpaceBuilder.version(5)
            .testCase(new TestCase("TEST_V5", 'F').assertions(1).executionTime(7).event(Event.failure("assertEqual", "Expected 'a', but was 'b'.")
                .callStack(testProcedure("TEST_V5", "600")).expected(new LogValue("a", "CHAR(1)")).actual(new LogValue("b", "CHAR(1)"))))
            .build();

        UnitTestSuite suite = parse(bytes);
        assertEquals(1, suite.getNumberFailures());

        UnitTestCase testCase = singleTestCase(suite);
        assertEquals(Outcome.FAILURE, testCase.getOutcome());
        assertEquals(1, testCase.getAssertions());
        assertEquals(7, testCase.getExecutionTime());

        UnitTestCaseEvent event = singleEvent(testCase);
        assertEquals(Outcome.FAILURE, event.getOutcome());
        assertNull(event.getAssertProcName());
        assertEquals("Expected 'a', but was 'b'.", event.getMessage());
        assertEquals(600, event.getStatementNumber());
        assertEquals("a", event.getExpected().getValue());
        assertEquals("CHAR(1)", event.getExpected().getDataType());
        assertEquals("b", event.getActual().getValue());
    }

    @Test
    public void testVersion4TestCase() {

        byte[] bytes = UserSpaceBuilder.version(4)
            .testCase(new TestCase("TEST_V4", 'E')
                .event(Event.error("Division by zero.").sender(new MessageInfo("QRNXIE", "QSYS", "QRNXIE", "QBUILD", "InqMsg", "7"))
                    .receiver(new MessageInfo("TESTSUITE", "MYLIB", "TESTSUITE", "MYLIB", "TEST_V4", "900"))))
            .build();

        UnitTestSuite suite = parse(bytes);
        assertEquals(1, suite.getNumberErrors());
        assertEquals("TESTSUITE", suite.getServiceProgram().getSourceMember());

        UnitTestCaseEvent event = singleEvent(singleTestCase(suite));
        assertEquals(Outcome.ERROR, event.getOutcome());
        assertEquals("Division by zero.", event.getMessage());
        assertEquals("InqMsg", event.getMessageSender().getProcedure());
        assertEquals(900, event.getStatementNumber());
        assertNull(event.getExpected());
        assertNull(event.getActual());
    }

    /**
     * Version 4 before the extension of 15.5.2025 has no type of the source in
     * the header.
     */
    @Test
    public void testVersion4WithoutTypeOfSource() {

        byte[] bytes = UserSpaceBuilder.version(4).withoutTypeOfSource()
            .testCase(new TestCase("TEST_V4", 'F').event(Event.failure("assertEqual", "Failed.").callStack(testProcedure("TEST_V4", "300")))).build();

        UnitTestSuite suite = parse(bytes);
        assertEquals("TESTSUITE", suite.getServiceProgram().getSourceMember());
        assertEquals("", suite.getServiceProgram().getSourceStreamFile());

        UnitTestCaseEvent event = singleEvent(singleTestCase(suite));
        assertEquals("Failed.", event.getMessage());
        assertEquals(300, event.getStatementNumber());
    }

    @Test
    public void testUnsupportedVersions() {
        for (int version : new int[] { 2, 3, 8 }) {
            byte[] bytes = UserSpaceBuilder.version(version).testCase(new TestCase("TEST", 'S')).build();
            assertRejected(bytes, version);

            // Length and version only: the version check must reject it
            // before the rest of the header is read.
            byte[] lengthAndVersion = ByteBuffer.allocate(8).putInt(8).putInt(version).array();
            assertRejected(lengthAndVersion, version);
        }
    }

    private void assertRejected(byte[] aBytes, int aVersion) {
        try {
            parse(aBytes);
            fail("Version " + aVersion + " must be rejected.");
        } catch (InvalidVersionException e) {
            assertEquals(aVersion, e.getVersion());
        }
    }

    @Test
    public void testSpooledFile() {

        byte[] bytes = UserSpaceBuilder.version(6).spooledFile("MYSYSTEM", "RPGUNIT", 3, "QZRCSRVS", "MYUSER", "123456")
            .testCase(new TestCase("TEST", 'S')).build();

        IRPGUnitSpooledFile spooledFile = parse(bytes).getSpooledFile();
        assertEquals(CONNECTION_NAME, spooledFile.getConnectionName());
        assertEquals("RPGUNIT", spooledFile.getName());
        assertEquals(3, spooledFile.getNumber());
        assertEquals("QZRCSRVS", spooledFile.getJobName());
        assertEquals("MYUSER", spooledFile.getJobUser());
        assertEquals("123456", spooledFile.getJobNumber());
    }

    @Test
    public void testNoSpooledFile() {

        byte[] bytes = UserSpaceBuilder.version(6).testCase(new TestCase("TEST", 'S')).build();

        assertNull(parse(bytes).getSpooledFile());
    }

    @Test
    public void testOnlyReturnedTestCasesAreRead() {

        byte[] bytes = UserSpaceBuilder.version(6).numberTestCases(3).numberTestCasesReturned(2).testCase(new TestCase("TEST_A", 'S').assertions(1))
            .testCase(new TestCase("TEST_B", 'F').assertions(1)).testCase(new TestCase("TEST_C", 'E')).build();

        UnitTestSuite suite = parse(bytes);
        assertEquals(3, suite.getNumberTestCases());

        UnitTestCase[] testCases = suite.getUnitTestCases();
        assertEquals(2, testCases.length);
        assertEquals("TEST_A", testCases[0].getProcedure());
        assertEquals("TEST_B", testCases[1].getProcedure());
        assertEquals(1, suite.getNumberFailures());
        assertEquals(0, suite.getNumberErrors());
    }

    private UnitTestSuite parse(byte[] aBytes) {
        I5ServiceProgram serviceProgram = new I5ServiceProgram("TESTSUITE", new I5Library("MYLIB", null));
        return parser.parse(aBytes, serviceProgram);
    }

    private static CallStackEntry testProcedure(String aProcedure, String aStatementNumber) {
        return new CallStackEntry("TESTSUITE", "MYLIB", "TESTSUITE", "MYLIB", aProcedure, aStatementNumber).sourceMember("QTESTCASES", "MYLIB",
            "TESTSUITE");
    }

    private static UnitTestCase singleTestCase(UnitTestSuite aSuite) {
        UnitTestCase[] testCases = aSuite.getUnitTestCases();
        assertEquals(1, testCases.length);
        return testCases[0];
    }

    private static UnitTestCaseEvent singleEvent(UnitTestCase aTestCase) {
        UnitTestCaseEvent[] events = aTestCase.getUnitTestCaseEvents();
        assertEquals(1, events.length);
        return events[0];
    }

    private static void assertEvent(UnitTestCaseEvent anEvent, Outcome anOutcome, String anAssertProcedure, int aStatementNumber) {
        assertEquals(anOutcome, anEvent.getOutcome());
        assertEquals(anAssertProcedure, anEvent.getAssertProcName());
        assertEquals(aStatementNumber, anEvent.getStatementNumber());
    }
}
