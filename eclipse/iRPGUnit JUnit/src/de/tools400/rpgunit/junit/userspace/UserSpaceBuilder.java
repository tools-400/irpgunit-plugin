/*******************************************************************************
 * Copyright (c) 2013-2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.junit.userspace;

import java.nio.ByteBuffer;
import java.nio.charset.Charset;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/**
 * Builds the bytes of the result user space, that the remote test driver
 * RUPGMRMT returns to the plug-in, so that the parser can be tested without an
 * IBM i.
 * <p>
 * The layouts follow the templates of
 * <code>host/iRPGUnit/QSRC/RMTRUNSRV.RPGLE</code> (<code>tmpl_testSuite</code>,
 * <code>tmpl_testCase_v6</code>, <code>tmpl_testCaseEvent_v6</code>,
 * <code>tmpl_logValue_v6</code>, <code>tmpl_callStkEnt_v5</code>,
 * <code>tmpl_sender_v5</code>) and, for versions 4 and 5, the layouts described
 * in the parser. Version 7 adds <code>numSkipped</code> to the header at offset
 * 154 and writes 0 to <code>reserved_0</code>, the former <code>lenEntry</code>
 * of test cases and events (SPEC.md of issue 25, section 5). The variable parts
 * are written in the order of the library: header, path of the source stream
 * file, then each test case with its text and its events. Text is encoded with
 * CCSID {@value #CCSID} by the Java runtime, not by jt400, so that the parser
 * is checked against an independent conversion.
 */
public class UserSpaceBuilder {

    /**
     * CCSID of the text fields.
     */
    public static final int CCSID = 37;

    private static final Charset EBCDIC = Charset.forName("IBM037");
    private static final byte EBCDIC_BLANK = 0x40;

    private static final int HEADER_LENGTH = 256;
    private static final int TEST_CASE_V4_LENGTH = 50;
    private static final int TEST_CASE_V5_LENGTH = 58;
    private static final int TEST_CASE_V6_LENGTH = 38;
    private static final int EVENT_V6_LENGTH = 46;
    private static final int MESSAGE_INFO_LENGTH = 58;
    private static final int CALL_STACK_ENTRY_LENGTH = 122;
    private static final int LOG_VALUE_V5_LENGTH = 23;
    private static final int LOG_VALUE_V6_LENGTH = 23;

    private static final String TYPE_MEMBER = "*MBR";
    private static final String TYPE_STMF = "*STMF";
    private final int version;

    private String testSuiteName = "TESTSUITE";
    private String testSuiteLibrary = "MYLIB";
    private String typeOfSource = TYPE_MEMBER;
    private String sourceFile = "QTESTCASES";
    private String sourceLibrary = "MYLIB";
    private String sourceMember = "TESTSUITE";
    private String sourceStreamFile = "";
    private String system = "";
    private String spooledFileName = "";
    private int spooledFileNumber = 0;
    private String jobName = "";
    private String jobUser = "";
    private String jobNumber = "";
    private Integer numberTestCases = null;
    private Integer numberTestCasesReturned = null;
    private Integer numberSkipped = null;

    private final List<TestCase> testCases = new ArrayList<>();

    private byte[] buffer = new byte[4096];
    private int length = 0;

    private UserSpaceBuilder(int aVersion) {
        version = aVersion;
    }

    /**
     * Starts a user space of the given version. The parser accepts versions 4
     * to 7; other values produce user spaces for negative tests.
     *
     * @param aVersion version written to the header
     * @return the builder
     */
    public static UserSpaceBuilder version(int aVersion) {
        return new UserSpaceBuilder(aVersion);
    }

    public UserSpaceBuilder testSuite(String aLibrary, String aName) {
        testSuiteLibrary = aLibrary;
        testSuiteName = aName;
        return this;
    }

    public UserSpaceBuilder sourceMember(String aFile, String aLibrary, String aMember) {
        typeOfSource = TYPE_MEMBER;
        sourceFile = aFile;
        sourceLibrary = aLibrary;
        sourceMember = aMember;
        sourceStreamFile = "";
        return this;
    }

    public UserSpaceBuilder sourceStreamFile(String aPath) {
        typeOfSource = TYPE_STMF;
        sourceFile = "";
        sourceLibrary = "";
        sourceMember = "";
        sourceStreamFile = aPath;
        return this;
    }

    /**
     * Writes a header without the type of the source (version 4 before the
     * extension of 15.5.2025): the fields from offset 136 on are blank.
     *
     * @return the builder
     */
    public UserSpaceBuilder withoutTypeOfSource() {
        typeOfSource = "";
        sourceStreamFile = "";
        return this;
    }

    public UserSpaceBuilder spooledFile(String aSystem, String aName, int aNumber, String aJobName, String aJobUser, String aJobNumber) {
        system = aSystem;
        spooledFileName = aName;
        spooledFileNumber = aNumber;
        jobName = aJobName;
        jobUser = aJobUser;
        jobNumber = aJobNumber;
        return this;
    }

    /**
     * Overrides <code>numTestCases</code> of the header. Default: number of
     * test cases added.
     *
     * @param aNumber number of test cases of the test suite
     * @return the builder
     */
    public UserSpaceBuilder numberTestCases(int aNumber) {
        numberTestCases = aNumber;
        return this;
    }

    /**
     * Overrides <code>numTestCasesRtn</code> of the header. Default: number of
     * test cases added.
     *
     * @param aNumber number of test cases returned
     * @return the builder
     */
    public UserSpaceBuilder numberTestCasesReturned(int aNumber) {
        numberTestCasesReturned = aNumber;
        return this;
    }

    /**
     * Overrides <code>numSkipped</code> of the header of version 7. Default:
     * number of test cases with the outcome <code>K</code>.
     *
     * @param aNumber number of skipped test cases
     * @return the builder
     */
    public UserSpaceBuilder numberSkipped(int aNumber) {
        numberSkipped = aNumber;
        return this;
    }

    /**
     * Adds a test case. Versions 4 and 5 have no events: there the first event
     * of the test case provides its message, sender, receiver, call stack and
     * values.
     *
     * @param aTestCase test case to add
     * @return the builder
     */
    public UserSpaceBuilder testCase(TestCase aTestCase) {
        testCases.add(aTestCase);
        return this;
    }

    /**
     * Returns the used part of the user space: as many bytes as the header
     * field <code>length</code> says.
     *
     * @return bytes of the user space
     */
    public byte[] build() {

        length = 0;
        int header = reserve(HEADER_LENGTH);

        int numRuns = 0;
        int numAsserts = 0;
        int numFailures = 0;
        int numErrors = 0;
        int numSkipped = 0;
        for (TestCase testCase : testCases) {
            numRuns++;
            numAsserts += testCase.assertions;
            if (testCase.outcome == 'F') {
                numFailures++;
            } else if (testCase.outcome == 'E') {
                numErrors++;
            } else if (testCase.outcome == 'K') {
                numSkipped++;
            }
        }

        putInt(header + 4, version);
        putChars(header + 8, testSuiteName, 10);
        putChars(header + 18, testSuiteLibrary, 10);
        putInt(header + 28, numRuns);
        putInt(header + 32, numAsserts);
        putInt(header + 36, numFailures);
        putInt(header + 40, numErrors);
        putInt(header + 48, numberTestCases != null ? numberTestCases : testCases.size());
        putChars(header + 52, system, 10);
        putChars(header + 62, spooledFileName, 10);
        putInt(header + 72, spooledFileNumber);
        putChars(header + 76, jobName, 10);
        putChars(header + 86, jobUser, 10);
        putChars(header + 96, jobNumber, 6);
        putChars(header + 102, sourceFile, 10);
        putChars(header + 112, sourceLibrary, 10);
        putChars(header + 122, sourceMember, 10);
        putInt(header + 132, numberTestCasesReturned != null ? numberTestCasesReturned : testCases.size());
        putChars(header + 136, typeOfSource, 10);
        if (TYPE_STMF.equals(typeOfSource)) {
            int path = putText(sourceStreamFile);
            putInt(header + 146, path);
            putInt(header + 150, sourceStreamFile.length());
        } else if (TYPE_MEMBER.equals(typeOfSource)) {
            putInt(header + 146, 0);
            putInt(header + 150, 0);
        } else {
            putChars(header + 146, "", 8);
        }
        if (version >= 7) {
            putInt(header + 154, numberSkipped != null ? numberSkipped : numSkipped);
            putChars(header + 158, "", 98);
        } else {
            putChars(header + 154, "", 102);
        }
        putInt(header + 44, length);
        for (TestCase testCase : testCases) {
            if (version >= 6) {
                writeTestCaseV6(testCase);
            } else {
                writeTestCaseV4V5(testCase);
            }
        }

        putInt(header, length);

        return Arrays.copyOf(buffer, length);
    }

    private void writeTestCaseV6(TestCase aTestCase) {

        int entry = reserve(TEST_CASE_V6_LENGTH);
        putInt(entry + 4, aTestCase.seqNbr);
        putChar(entry + 10, aTestCase.outcome);
        putChar(entry + 11, ' ');
        putInt(entry + 12, aTestCase.assertions);
        putLong(entry + 16, aTestCase.executionTime);
        putInt(entry + 24, putText(aTestCase.name));
        putShort(entry + 28, aTestCase.name.length());
        putInt(entry + 30, aTestCase.events.size());
        putInt(entry + 34, length);

        for (Event event : aTestCase.events) {
            writeEventV6(event);
        }

        putShort(entry + 8, lenEntryV6(entry));
        putInt(entry, length);
    }

    private void writeEventV6(Event anEvent) {

        int entry = reserve(EVENT_V6_LENGTH);
        putChar(entry, anEvent.outcome);
        putChar(entry + 1, anEvent.reserved2);

        if (anEvent.assertProcedure != null) {
            putInt(entry + 8, putText(anEvent.assertProcedure));
            putShort(entry + 12, anEvent.assertProcedure.length());
        }
        if (anEvent.message != null) {
            putInt(entry + 14, putText(anEvent.message));
            putShort(entry + 18, anEvent.message.length());
        }
        if (anEvent.sender != null) {
            int sender = writeMessageInfo(anEvent.sender);
            putInt(entry + 20, sender);
            putShort(entry + 24, length - sender);
        }
        if (anEvent.receiver != null) {
            int receiver = writeMessageInfo(anEvent.receiver);
            putInt(entry + 26, receiver);
            putShort(entry + 30, length - receiver);
        }
        if (!anEvent.callStack.isEmpty()) {
            putInt(entry + 32, writeCallStack(anEvent.callStack));
            putShort(entry + 36, anEvent.callStack.size());
        }
        if (anEvent.expected != null) {
            putInt(entry + 38, writeLogValueV6(anEvent.expected));
        }
        if (anEvent.actual != null) {
            putInt(entry + 42, writeLogValueV6(anEvent.actual));
        }

        putShort(entry + 2, lenEntryV6(entry));
        putInt(entry + 4, length);
    }

    /**
     * Returns the value of the field behind <code>seqNbr</code> of a test case
     * and behind <code>logLevel</code> of an event: <code>lenEntry</code> up to
     * version 6, <code>reserved_0</code> since version 7, where the library
     * always writes 0.
     *
     * @param anEntry offset of the test case or event, whose variable parts
     *        have been written
     * @return value of the field
     */
    private int lenEntryV6(int anEntry) {
        if (version >= 7) {
            return 0;
        }
        return length - anEntry;
    }

    private void writeTestCaseV4V5(TestCase aTestCase) {

        Event event;
        if (aTestCase.events.isEmpty()) {
            event = new Event(aTestCase.outcome, null);
        } else {
            event = aTestCase.events.get(0);
        }

        int entry = reserve(version == 4 ? TEST_CASE_V4_LENGTH : TEST_CASE_V5_LENGTH);
        putChar(entry + 6, aTestCase.outcome);
        putChar(entry + 7, ' ');
        putInt(entry + 8, aTestCase.assertions);
        putLong(entry + 12, aTestCase.executionTime);
        putInt(entry + 20, putText(aTestCase.name));
        putShort(entry + 24, aTestCase.name.length());

        if (event.message != null) {
            putInt(entry + 26, putText(event.message));
            putShort(entry + 30, event.message.length());
        }
        if (event.sender != null) {
            int sender = writeMessageInfo(event.sender);
            putInt(entry + 32, sender);
            putShort(entry + 36, length - sender);
        }
        if (event.receiver != null) {
            int receiver = writeMessageInfo(event.receiver);
            putInt(entry + 38, receiver);
            putShort(entry + 42, length - receiver);
        }
        if (!event.callStack.isEmpty()) {
            putInt(entry + 44, writeCallStack(event.callStack));
            putShort(entry + 48, event.callStack.size());
        }
        if (version >= 5) {
            if (event.expected != null) {
                putInt(entry + 50, writeLogValueV5(event.expected, event.assertProcedure));
            }
            if (event.actual != null) {
                putInt(entry + 54, writeLogValueV5(event.actual, event.assertProcedure));
            }
        }

        putShort(entry + 4, length - entry);
        putInt(entry, length);
    }

    private int writeMessageInfo(MessageInfo anInfo) {

        int entry = reserve(MESSAGE_INFO_LENGTH);
        putChars(entry + 2, anInfo.program, 10);
        putChars(entry + 12, anInfo.programLibrary, 10);
        putChars(entry + 22, anInfo.module, 10);
        putChars(entry + 32, anInfo.moduleLibrary, 10);
        putChars(entry + 42, anInfo.statementNumber, 10);
        putInt(entry + 52, putText(anInfo.procedure));
        putShort(entry + 56, anInfo.procedure.length());
        putShort(entry, length - entry);

        return entry;
    }

    private int writeCallStack(List<CallStackEntry> aCallStack) {

        int first = length;

        for (CallStackEntry stackEntry : aCallStack) {
            int entry = reserve(CALL_STACK_ENTRY_LENGTH);
            putChars(entry + 6, stackEntry.program, 10);
            putChars(entry + 16, stackEntry.programLibrary, 10);
            putChars(entry + 26, stackEntry.module, 10);
            putChars(entry + 36, stackEntry.moduleLibrary, 10);
            putChars(entry + 46, stackEntry.statementNumber, 10);
            if (stackEntry.sourceStreamFile != null) {
                putChars(entry + 62, "", 30);
                putChars(entry + 92, TYPE_STMF, 10);
                putInt(entry + 102, putText(stackEntry.sourceStreamFile));
                putInt(entry + 106, stackEntry.sourceStreamFile.length());
            } else {
                putChars(entry + 62, stackEntry.sourceFile, 10);
                putChars(entry + 72, stackEntry.sourceLibrary, 10);
                putChars(entry + 82, stackEntry.sourceMember, 10);
                putChars(entry + 92, TYPE_MEMBER, 10);
            }
            // reserved, blank like the library writes it
            putChars(entry + 110, "", 12);
            putInt(entry + 56, putText(stackEntry.procedure));
            putShort(entry + 60, stackEntry.procedure.length());
            putShort(entry + 4, length - entry);
            putInt(entry, length);
        }

        return first;
    }

    private int writeLogValueV6(LogValue aValue) {

        int entry = reserve(LOG_VALUE_V6_LENGTH);
        putShort(entry + 2, aValue.value.length());
        putShort(entry + 4, aValue.originalLength);
        putChar(entry + 12, aValue.truncated);
        putInt(entry + 13, putText(aValue.value));
        putInt(entry + 6, putText(aValue.dataType));
        putShort(entry + 10, aValue.dataType.length());
        putShort(entry, length - entry);

        return entry;
    }

    private int writeLogValueV5(LogValue aValue, String anAssertProcedure) {

        String assertProcedure = anAssertProcedure != null ? anAssertProcedure : "";
        int entry = reserve(LOG_VALUE_V5_LENGTH);
        putShort(entry + 2, aValue.value.length());
        putShort(entry + 4, aValue.originalLength);
        putChar(entry + 18, aValue.truncated);
        putInt(entry + 19, putText(aValue.value));
        putInt(entry + 6, putText(aValue.dataType));
        putShort(entry + 10, aValue.dataType.length());
        putInt(entry + 12, putText(assertProcedure));
        putShort(entry + 16, assertProcedure.length());
        putShort(entry, length - entry);

        return entry;
    }

    private int reserve(int aLength) {
        int offset = length;
        ensureCapacity(length + aLength);
        Arrays.fill(buffer, offset, offset + aLength, (byte)0x00);
        length = length + aLength;
        return offset;
    }

    private int putText(String aText) {
        byte[] bytes = aText.getBytes(EBCDIC);
        int offset = reserve(bytes.length);
        System.arraycopy(bytes, 0, buffer, offset, bytes.length);
        return offset;
    }

    private void putChars(int anOffset, String aText, int aLength) {
        byte[] bytes = aText.getBytes(EBCDIC);
        if (bytes.length > aLength) {
            throw new IllegalArgumentException("Value too long for field of " + aLength + " bytes: " + aText);
        }
        Arrays.fill(buffer, anOffset, anOffset + aLength, EBCDIC_BLANK);
        System.arraycopy(bytes, 0, buffer, anOffset, bytes.length);
    }

    private void putChar(int anOffset, char aChar) {
        putChars(anOffset, String.valueOf(aChar), 1);
    }

    private void putShort(int anOffset, int aValue) {
        ByteBuffer.wrap(buffer, anOffset, 2).putShort((short)aValue);
    }

    private void putInt(int anOffset, int aValue) {
        ByteBuffer.wrap(buffer, anOffset, 4).putInt(aValue);
    }

    private void putLong(int anOffset, long aValue) {
        ByteBuffer.wrap(buffer, anOffset, 8).putLong(aValue);
    }

    private void ensureCapacity(int aCapacity) {
        if (aCapacity > buffer.length) {
            buffer = Arrays.copyOf(buffer, Math.max(aCapacity, buffer.length * 2));
        }
    }

    /**
     * Test case of the user space.
     */
    public static class TestCase {

        private final String name;
        private final char outcome;
        private int seqNbr = 0;
        private int assertions = 0;
        private long executionTime = 0;
        private final List<Event> events = new ArrayList<>();

        public TestCase(String aName, char anOutcome) {
            name = aName;
            outcome = anOutcome;
        }

        public TestCase seqNbr(int aSeqNbr) {
            seqNbr = aSeqNbr;
            return this;
        }

        public TestCase assertions(int anAssertions) {
            assertions = anAssertions;
            return this;
        }

        public TestCase executionTime(long aMilliseconds) {
            executionTime = aMilliseconds;
            return this;
        }

        public TestCase event(Event anEvent) {
            events.add(anEvent);
            return this;
        }
    }

    /**
     * Event of a test case: an assertion, a failure, an error, a skip or a log
     * message.
     */
    public static class Event {

        private final char outcome;
        private char reserved2 = ' ';
        private final String assertProcedure;
        private String message = null;
        private MessageInfo sender = null;
        private MessageInfo receiver = null;
        private final List<CallStackEntry> callStack = new ArrayList<>();
        private LogValue expected = null;
        private LogValue actual = null;

        private Event(char anOutcome, String anAssertProcedure) {
            outcome = anOutcome;
            assertProcedure = anAssertProcedure;
        }

        public static Event success(String anAssertProcedure) {
            return new Event('S', anAssertProcedure);
        }

        public static Event failure(String anAssertProcedure, String aMessage) {
            return new Event('F', anAssertProcedure).message(aMessage);
        }

        public static Event error(String aMessage) {
            return new Event('E', null).message(aMessage);
        }

        /**
         * Creates the event of <code>skip()</code> (version 7).
         *
         * @param aMessage message of <code>skip()</code> or <code>null</code>
         *        for <code>skip()</code> without a message
         * @return the event
         */
        public static Event skip(String aMessage) {
            return new Event('K', "skip").message(aMessage);
        }

        public static Event logDebug(String aMessage) {
            return new Event('L', "logDebug").reserved2('D').message(aMessage);
        }

        public static Event logInfo(String aMessage) {
            return new Event('L', "logInfo").reserved2('I').message(aMessage);
        }

        public static Event logWarning(String aMessage) {
            return new Event('L', "logWarning").reserved2('W').message(aMessage);
        }

        /**
         * Creates an event with any outcome, e.g. for negative tests.
         *
         * @param anOutcome outcome of the event
         * @param anAssertProcedure name of the assert procedure or
         *        <code>null</code>
         * @return the event
         */
        public static Event raw(char anOutcome, String anAssertProcedure) {
            return new Event(anOutcome, anAssertProcedure);
        }

        /**
         * Sets <code>reserved_2</code> of the event, which is
         * <code>logLevel</code> of a log event since version 7.
         *
         * @param aValue value of the field
         * @return the event
         */
        public Event reserved2(char aValue) {
            reserved2 = aValue;
            return this;
        }

        public Event message(String aMessage) {
            message = aMessage;
            return this;
        }

        public Event sender(MessageInfo aSender) {
            sender = aSender;
            return this;
        }

        public Event receiver(MessageInfo aReceiver) {
            receiver = aReceiver;
            return this;
        }

        public Event callStack(CallStackEntry... anEntries) {
            callStack.addAll(Arrays.asList(anEntries));
            return this;
        }

        public Event expected(LogValue aValue) {
            expected = aValue;
            return this;
        }

        public Event actual(LogValue aValue) {
            actual = aValue;
            return this;
        }
    }

    /**
     * Sender or receiver of the message of an error.
     */
    public static class MessageInfo {

        private final String program;
        private final String programLibrary;
        private final String module;
        private final String moduleLibrary;
        private final String procedure;
        private final String statementNumber;

        public MessageInfo(String aProgram, String aProgramLibrary, String aModule, String aModuleLibrary, String aProcedure,
            String aStatementNumber) {
            program = aProgram;
            programLibrary = aProgramLibrary;
            module = aModule;
            moduleLibrary = aModuleLibrary;
            procedure = aProcedure;
            statementNumber = aStatementNumber;
        }
    }

    /**
     * Entry of the call stack of an event.
     */
    public static class CallStackEntry {

        private final String program;
        private final String programLibrary;
        private final String module;
        private final String moduleLibrary;
        private final String procedure;
        private final String statementNumber;
        private String sourceFile = "";
        private String sourceLibrary = "";
        private String sourceMember = "";
        private String sourceStreamFile = null;

        public CallStackEntry(String aProgram, String aProgramLibrary, String aModule, String aModuleLibrary, String aProcedure,
            String aStatementNumber) {
            program = aProgram;
            programLibrary = aProgramLibrary;
            module = aModule;
            moduleLibrary = aModuleLibrary;
            procedure = aProcedure;
            statementNumber = aStatementNumber;
        }

        public CallStackEntry sourceMember(String aFile, String aLibrary, String aMember) {
            sourceFile = aFile;
            sourceLibrary = aLibrary;
            sourceMember = aMember;
            sourceStreamFile = null;
            return this;
        }

        public CallStackEntry sourceStreamFile(String aPath) {
            sourceStreamFile = aPath;
            return this;
        }
    }

    /**
     * Expected or actual value of an assertion.
     */
    public static class LogValue {

        private final String value;
        private final String dataType;
        private final int originalLength;
        private final char truncated;

        public LogValue(String aValue, String aDataType) {
            this(aValue, aDataType, aValue.length(), ' ');
        }

        public LogValue(String aValue, String aDataType, int anOriginalLength, char aTruncated) {
            value = aValue;
            dataType = aDataType;
            originalLength = anOriginalLength;
            truncated = aTruncated;
        }
    }
}
