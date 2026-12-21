/*******************************************************************************
 * Copyright (c) 2013-2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.jobs.ibmi.userspace;

import java.util.Date;

import com.ibm.as400.access.AS400Bin2;
import com.ibm.as400.access.AS400Bin4;
import com.ibm.as400.access.AS400Bin8;
import com.ibm.as400.access.CharConverter;

import de.tools400.rpgunit.core.exceptions.InvalidUserSpaceException;
import de.tools400.rpgunit.core.exceptions.InvalidVersionException;
import de.tools400.rpgunit.core.helpers.StringHelper;
import de.tools400.rpgunit.core.model.ibmi.I5ServiceProgram;
import de.tools400.rpgunit.core.model.local.UnitTestCallStackEntry;
import de.tools400.rpgunit.core.model.local.UnitTestCase;
import de.tools400.rpgunit.core.model.local.UnitTestCaseEvent;
import de.tools400.rpgunit.core.model.local.UnitTestLogValue;
import de.tools400.rpgunit.core.model.local.UnitTestMessageReceiver;
import de.tools400.rpgunit.core.model.local.UnitTestMessageSender;
import de.tools400.rpgunit.core.model.local.UnitTestReportFile;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;

/**
 * Parses the user space, in which the remote test driver RUPGMRMT returns the
 * result of a test suite. Works on the bytes of the user space, so that it
 * needs no connection to an IBM i.
 */
@SuppressWarnings("unused")
public class UnitTestResultParser {

    private static final String EMPTY_STRING = ""; //$NON-NLS-1$

    private static final String TYPE_STMF = "*STMF";
    private static final String TYPE_MEMBER = "*MBR";

    /**
     * User space version number 4. Introduced 01.04.2024.<br>
     * Added message 'receiver' and program library name.
     */
    private static final int VERSION_4 = 4;

    /**
     * User space version number 5. Introduced 03.10.2025.<br>
     * Added message 'expected' and 'actual' values.
     */
    private static final int VERSION_5 = 5;

    /**
     * User space version number 6. Introduced 13.12.2025.<br>
     * Added option for processing all assertions. Added assertion events as
     * children of test cases.
     */
    private static final int VERSION_6 = 6;

    /**
     * User space version number 7. Introduced with issue 25.<br>
     * Added the number of skipped test cases to the header, the outcome
     * 'skipped' of test cases and events and log events with their log level.
     * The layouts of test cases and events are the ones of version 6, but their
     * 'lenEntry' is 'reserved_0' and always 0, and the 'seqNbr' of test cases
     * is 'reserved_2' and always 0.
     */
    private static final int VERSION_7 = 7;

    /*
     * User space: Header of test sute.
     */

    /**
     * Total length of the header of the test result in the response user space.
     */
    private static final int HEADER_LENGTH = 256;

    /**
     * Integer. Total size of the user space.
     */
    private static final int HEADER_TOTAL_LENGTH = 4;

    /**
     * Integer. Header version number.
     */
    private static final int HEADER_VERSION = 4;

    /**
     * String. Qualified name of the test suite service program.
     */
    private static final int HEADER_TEST_SUITE = 20;

    /**
     * Integer. Number of executed test cases.
     */
    private static final int HEADER_NUM_RUNS = 4;

    /**
     * Integer. Number of assertions in the test case.
     */
    private static final int HEADER_NUM_ASSERTIONS = 4;

    /**
     * Integer. Number of failed assertions.
     */
    private static final int HEADER_NUM_FAILURES = 4;

    /**
     * Integer. Number of test cases that were cancled by an *ESCAPE message.
     */
    private static final int HEADER_NUM_ERRORS = 4;

    /**
     * Integer. Offset from the start of the user space to the first test case
     * entry.
     */
    private static final int HEADER_OFFSET_TESTCASES = 4;

    /**
     * Integer. Total number of test cases of test suite.
     */
    private static final int HEADER_NUM_TESTCASES = 4;

    /**
     * String. Spooled File: Name of the iSeries System.
     */
    private static final int HEADER_SYSTEM = 10;

    /**
     * String. Spooled File: Name.
     */
    private static final int HEADER_SPLF_NAME = 10;

    /**
     * Integer. Spooled File: Number.
     */
    private static final int HEADER_SPLF_NUMBER = 4;

    /**
     * String. Job: Name.
     */
    private static final int HEADER_JOB_NAME = 10;

    /**
     * String. Job: User.
     */
    private static final int HEADER_JOB_USER = 10;

    /**
     * String. Job: Number.
     */
    private static final int HEADER_JOB_NUMBER = 6;

    /**
     * String. Source Member: File Name
     */
    private static final int HEADER_SOURCE_FILE = 10;

    /**
     * String. Source Member: Library
     */
    private static final int HEADER_SOURCE_LIBRARY = 10;

    /**
     * String. Source Member: Member Name
     */
    private static final int HEADER_SOURCE_MEMBER = 10;

    /**
     * Integer. Number of test cases returned.
     */
    private static final int HEADER_NUM_TEST_CASES_RTN = 4;

    /**
     * String type of source: *MBR | *STMF.<br>
     * Added: 15.5.2025
     */
    private static final int HEADER_TYPE_OF_SOURCE = 10;

    /**
     * Integer. Offset to the source stream file name.<br>
     * Added: 15.5.2025
     */
    private static final int HEADER_OFFSET_SOURCE_STREAM_FILE = 4;

    /**
     * Integer. Length of the source stream file name.<br>
     * Added: 15.5.2025
     */
    private static final int HEADER_LENGTH_SOURCE_STREAM_FILE = 4;

    /**
     * String. Reserved.
     */
    private static final int HEADER_RESERVED = 102;

    /**
     * Integer. Offset of the number of skipped test cases in the header,
     * counted from the start of the user space. Version 7 and later; the first
     * four bytes of the reserved field before.
     */
    private static final int HEADER_OFFSET_NUMBER_SKIPPED = 154;

    /*
     * User space: Names of the fields, that are checked by the model.
     */

    private static final String FIELD_TEST_CASE_OUTCOME = "tmpl_testCase_v6.outcome"; //$NON-NLS-1$
    private static final String FIELD_TEST_CASE_EVENT_OUTCOME = "tmpl_testCaseEvent_v6.outcome"; //$NON-NLS-1$
    private static final String FIELD_TEST_CASE_EVENT_LOG_LEVEL = "tmpl_testCaseEvent_v6.logLevel"; //$NON-NLS-1$

    /*
     * User space: Test case entries.
     */

    /**
     * Total length of a test case entry in the response user space.
     */
    private static final int ENTRY_LENGTH = 384;

    /**
     * Integer. Length of the test case entry.
     */
    private static final int ENTRY_TOTAL_LENGTH = 4;

    /**
     * String. Outcome (result) of a test case in the response user space.
     */
    private static final int ENTRY_OUTCOME = 1;

    /**
     * String. Reserved.
     */
    private static final int ENTRY_RESERVED_1 = 1;

    /**
     * String. Statement number of the assertion.
     */
    private static final int ENTRY_STATEMENT_NUMBER = 10;

    /**
     * Integer. Number of assertions of a test case in the response user space.
     */
    private static final int ENTRY_ASSERTIONS = 4;

    /**
     * Integer. Number of call stack entries.
     */
    private static final int ENTRY_NUM_CALL_STACK_ENTRIES = 4;

    /**
     * Integer. Offset from the beginning of the user space to the next test
     * case entry.
     */
    private static final int ENTRY_OFFSET_NEXT = 4;

    /**
     * String. Reserved.
     */
    private static final int ENTRY_LENGTH_PROCEDURE = 2;

    /**
     * Short. Length of exception message.
     */
    private static final int ENTRY_LENGTH_EXCP_MESSAGE = 2;

    /**
     * String. Name of the test case (procedure) in the response user space.
     */
    private static final int ENTRY_PROCEDURE = 100;

    /*
     * User space: Call Stack Entries
     */

    /**
     * String. Name of the program that contains the module.
     */
    private static final int CALL_STACK_PROGRAM = 10;

    /**
     * String. Name of the library that contains the program that contains the
     * module.
     */
    private static final int CALL_STACK_PROGRAM_LIB = 10;

    /**
     * String. Name of the module that contains the procedure.
     */
    private static final int CALL_STACK_MODULE = 10;

    /**
     * String. Name of the library that contains the module that contains the
     * procedure.
     */
    private static final int CALL_STACK_MODULE_LIB = 10;

    /**
     * String. Statement number.
     */
    private static final int CALL_STACK_STATEMENT_NUMBER = 10;

    /**
     * Integer. Length of the call stack entry.
     */
    private static final int CALL_STACK_LENGTH = 4;

    /**
     * Integer. Offset from the beginning of the user space to the next call
     * stack entry.
     */
    private static final int CALL_STACK_OFFSET_NEXT = 4;

    /**
     * String. Reserved.
     */
    private static final int CALL_STACK_RESERVED_1 = 8;

    /**
     * Short. Length of the procedure name.
     */
    private static final int CALL_STACK_LENGTH_PROCEDURE = 2;

    /**
     * String. Name of the procedure.
     */
    private static final int CALL_STACK_PROCEDURE = 256;

    /**
     * String. Source Member: File Name
     */
    private static final int CALL_STACK_SOURCE_FILE = 10;

    /**
     * String. Source Member: Library
     */
    private static final int CALL_STACK_SOURCE_LIBRARY = 10;

    /**
     * String. Source Member: Member Name
     */
    private static final int CALL_STACK_SOURCE_MEMBER = 10;

    /**
     * String type of source: *MBR | *STMF.<br>
     * Added: 15.5.2025
     */
    private static final int CALL_STACK_TYPE_OF_SOURCE = 10;

    /**
     * Integer. Offset to the source stream file name.<br>
     * Added: 15.5.2025
     */
    private static final int CALL_STACK_OFFSET_SOURCE_STREAM_FILE = 4;

    /**
     * Integer. Length of the source stream file name.<br>
     * Added: 15.5.2025
     */
    private static final int CALL_STACK_LENGTH_SOURCE_STREAM_FILE = 4;

    private final CharConverter charConverter;

    private final String connectionName;

    private final AS400Bin2 shortConv = new AS400Bin2();

    private final AS400Bin4 intConv = new AS400Bin4();

    private final AS400Bin8 longConv = new AS400Bin8();

    /**
     * Constructor of the parser.
     * 
     * @param aCharConverter Converter for the CCSID of the job that wrote the
     *        user space.
     * @param aConnectionName Name of the connection, that is set as system of
     *        the spooled file of the test report.
     */
    public UnitTestResultParser(CharConverter aCharConverter, String aConnectionName) {
        charConverter = aCharConverter;
        connectionName = aConnectionName;
    }

    /**
     * Parses the result user space of a test suite.
     * 
     * @param aUserSpaceBytes Used part of the user space, starting at offset 0
     *        with the total length of the data.
     * @param aServiceprogram Test suite (service program) the result belongs
     *        to.
     * @return Result of the test suite.
     * @throws InvalidVersionException if the version of the user space is not
     *         supported.
     * @throws InvalidUserSpaceException if an outcome or a log level of version
     *         6 or 7 is not known.
     */
    public UnitTestSuite parse(byte[] aUserSpaceBytes, I5ServiceProgram aServiceprogram) {

        UnitTestSuite testResult = new UnitTestSuite(aServiceprogram);

        // @formatter:off
        /*
         * Structure of user space:
         *  
         *   tmpl_testSuite
         *     tmpl_testCase_v4         Array(n)
         *       tmpl_callStkEnt_V4     Array(0..64)
         *       or
         *       tmpl_sender_V4
         *       tmpl_receiver_V4
         *
         * Structure of test suite header: 
         * 
         * D tmpl_testSuite  DS           256    qualified template
         * D  length                       10I 0
         * D  version                      10I 0
         * D  testSuite                          likeds(Object_t)
         * D  numRuns                      10I 0
         * D  numAsserts                   10I 0
         * D  numFailures                  10I 0
         * D  numErrors                    10I 0
         * D  offsTestCases                10I 0
         * D  numTestCases                 10I 0
         * D  system                       10A
         * D  splF_name                    10A
         * D  splF_nbr                     10I 0
         * D  job_name                     10A
         * D  job_user                     10A
         * D  job_nbr                       6A
         * D  qSrcMbr                            likeds(SrcMbr_t)
         * D  numTestCasesRtn...
         * D                               10I 0
         * D  reserved1                   120A
         * 
         *   Length over all: 256
         *
         * Version 7: 'numSkipped 10I 0' at offset 154, behind the fields of
         * the extension of 15.5.2025 (typeOfSrc, offsSrcStmf, lenSrcStmf).
         */
        // @formatter:on

        int[] offset = new int[] { 0 };
        int headerLength = extractInt(aUserSpaceBytes, offset);
        int tVersion = extractInt(aUserSpaceBytes, offset);
        if (tVersion != VERSION_4 && tVersion != VERSION_5 && tVersion != VERSION_6 && tVersion != VERSION_7) {
            throw new InvalidVersionException(tVersion);
        }

        String tSrvPgm = extractString(aUserSpaceBytes, offset, HEADER_TEST_SUITE);
        int tNumberRuns = extractInt(aUserSpaceBytes, offset);
        int tNumberAssertions = extractInt(aUserSpaceBytes, offset);
        int tNumberFailures = extractInt(aUserSpaceBytes, offset);
        int tNumberErrors = extractInt(aUserSpaceBytes, offset);
        int tOffsetTestCases = extractInt(aUserSpaceBytes, offset);
        int tNumberTestCases = extractInt(aUserSpaceBytes, offset);

        String tSystem = extractString(aUserSpaceBytes, offset, HEADER_SYSTEM).trim();
        String tSplfName = extractString(aUserSpaceBytes, offset, HEADER_SPLF_NAME).trim();
        int tSplfNumber = extractInt(aUserSpaceBytes, offset);
        String tJobName = extractString(aUserSpaceBytes, offset, HEADER_JOB_NAME).trim();
        String tJobUser = extractString(aUserSpaceBytes, offset, HEADER_JOB_USER).trim();
        String tJobNumber = extractString(aUserSpaceBytes, offset, HEADER_JOB_NUMBER).trim();

        String tSrcFile = extractString(aUserSpaceBytes, offset, HEADER_SOURCE_FILE).trim();
        String tSrcLibrary = extractString(aUserSpaceBytes, offset, HEADER_SOURCE_LIBRARY).trim();
        String tSrcMember = extractString(aUserSpaceBytes, offset, HEADER_SOURCE_MEMBER).trim();

        int numTestCasesRtn = extractInt(aUserSpaceBytes, offset);

        // Read at its absolute offset, because the path of a source stream
        // file may follow the header.
        int tNumberSkipped = 0;
        if (tVersion >= VERSION_7) {
            tNumberSkipped = extractInt(aUserSpaceBytes, new int[] { HEADER_OFFSET_NUMBER_SKIPPED });
        }

        // Varying length portion of header (extension of V4 header, 15.5.2025)
        boolean isV4Extended = false;
        String tSourceStreamFile = "";
        if ((offset[0] + HEADER_TYPE_OF_SOURCE) < headerLength) {
            String tTypeOfSource = extractString(aUserSpaceBytes, offset, HEADER_TYPE_OF_SOURCE).trim();
            if (TYPE_STMF.equals(tTypeOfSource)) {
                int tOffsetSourceStreamFile = extractInt(aUserSpaceBytes, offset);
                int tLengthSourceStreamFile = extractInt(aUserSpaceBytes, offset);
                offset[0] = tOffsetSourceStreamFile;
                tSourceStreamFile = extractString(aUserSpaceBytes, offset, tLengthSourceStreamFile).trim();
                isV4Extended = true;
            } else if (TYPE_MEMBER.equals(tTypeOfSource)) {
                isV4Extended = true;
            } else {
                isV4Extended = false;
            }
        }

        testResult.setRuns(tNumberRuns);
        testResult.setNumberTestCases(tNumberTestCases);
        testResult.setUserSpaceSize(headerLength);

        testResult.getServiceProgram().setSourceFile(tSrcFile);
        testResult.getServiceProgram().setSourceLibrary(tSrcLibrary);
        testResult.getServiceProgram().setSourceMember(tSrcMember);
        testResult.getServiceProgram().setSourceStreamFIle(tSourceStreamFile);

        if (tSplfName != null && tSplfName.trim().length() > 0) {
            UnitTestReportFile tSpooledFile = new UnitTestReportFile(aServiceprogram.getPath());
            tSpooledFile.setSystem(connectionName);
            tSpooledFile.setName(tSplfName);
            tSpooledFile.setNumber(tSplfNumber);
            tSpooledFile.setJobName(tJobName);
            tSpooledFile.setJobUser(tJobUser);
            tSpooledFile.setJobNumber(tJobNumber);
            testResult.setSpooledFile(tSpooledFile);
        } else {
            testResult.setSpooledFile(null);
        }

        if (tVersion == VERSION_6 || tVersion == VERSION_7) {
            retrieveTestCasesV6(aUserSpaceBytes, aUserSpaceBytes.length, tOffsetTestCases, numTestCasesRtn, testResult);
        } else if (tVersion == VERSION_5) {
            retrieveTestCasesV5(aUserSpaceBytes, aUserSpaceBytes.length, tOffsetTestCases, numTestCasesRtn, testResult);
        } else if (tVersion == VERSION_4) {
            retrieveTestCasesV4(aUserSpaceBytes, aUserSpaceBytes.length, tOffsetTestCases, numTestCasesRtn, testResult, isV4Extended);
        } else {
            throw new InvalidVersionException(tVersion);
        }

        assert tNumberAssertions == testResult.getNumberAssertions() : "Number of assertions does not match"; //$NON-NLS-1$
        assert tVersion < VERSION_7 || tNumberSkipped == testResult.getNumberSkipped() : "Number of skipped test cases does not match"; //$NON-NLS-1$

        return testResult;
    }

    private void retrieveTestCasesV4(byte[] aUserSpaceBytes, int aTotalLength, int anOffsetTestCases, int numTestCasesRtn, UnitTestSuite aTestSuite,
        boolean isV4Extended) {

        // @formatter:off
        /* 
         * Structure of test case entry: 
         *   
         * D tmpl_testCase_v4...
         * D                 DS            50    qualified template
         * D  offsNextEntry                10i 0
         * D  lenEntry                      5i 0
         * D  result                        1a
         * D  reserved_1                    1a
         * D  numAsserts                   10i 0
         * D  execTime                     20i 0
         * D  offsTestCaseText...
         * D                               10i 0
         * D  lenTestCaseText...
         * D                                5i 0
         * D  offsExcpMsg                  10i 0
         * D  lenExcpMsg                    5i 0
         * D  offsSndInf                   10i 0
         * D  lenSndInf                     5i 0
         * D  offsRcvInf                   10i 0
         * D  lenRcvInf                     5i 0
         * D  offsCallStkE                 10i 0
         * D  numCallStkE                   5i 0
         *   
         *   Length over all: 50
         */
        // @formatter:on

        int[] tOffset = { anOffsetTestCases };

        Date tLastRunDate = new Date();

        for (int i = 0; i < numTestCasesRtn; i++) {

            int tOffsNextEntry = extractInt(aUserSpaceBytes, tOffset);
            short tLenEntry = extractShort(aUserSpaceBytes, tOffset);

            String tOutcome = extractString(aUserSpaceBytes, tOffset, 1);
            String reserved_1 = extractString(aUserSpaceBytes, tOffset, 1);

            int tNumAsserts = extractInt(aUserSpaceBytes, tOffset);
            long tExecutionTime = extractLong(aUserSpaceBytes, tOffset);

            int tOffsTestCaseText = extractInt(aUserSpaceBytes, tOffset);
            short tLenTestCaseText = extractShort(aUserSpaceBytes, tOffset);

            int tOffsExcpMsg = extractInt(aUserSpaceBytes, tOffset);
            short tLenExcpMsg = extractShort(aUserSpaceBytes, tOffset);

            int tOffsSndInf = extractInt(aUserSpaceBytes, tOffset);
            short tLenSndInf = extractShort(aUserSpaceBytes, tOffset);

            int tOffsRcvInf = extractInt(aUserSpaceBytes, tOffset);
            short tLenRcvInf = extractShort(aUserSpaceBytes, tOffset);

            int tOffsCallStkE = extractInt(aUserSpaceBytes, tOffset);
            short tNumCallStkE = extractShort(aUserSpaceBytes, tOffset);

            String tTestCaseText;
            if (tOffsTestCaseText > 0 && tLenTestCaseText > 0) {
                tOffset[0] = tOffsTestCaseText;
                tTestCaseText = extractString(aUserSpaceBytes, tOffset, tLenTestCaseText).trim();
            } else {
                tTestCaseText = EMPTY_STRING;
            }

            String tExcpMsg;
            if (tOffsExcpMsg > 0 && tLenExcpMsg > 0) {
                tOffset[0] = tOffsExcpMsg;
                tExcpMsg = extractString(aUserSpaceBytes, tOffset, tLenExcpMsg).trim();
            } else {
                tExcpMsg = EMPTY_STRING;
            }

            UnitTestMessageSender tSender;
            if (tOffsSndInf > 0) {
                tOffset[0] = tOffsSndInf;
                short tlenSender = extractShort(aUserSpaceBytes, tOffset);
                String tPgmNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tPgmLibNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tModNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tModLibNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tSpecNb = extractString(aUserSpaceBytes, tOffset, 10);
                int tOffsProcNm = extractInt(aUserSpaceBytes, tOffset);
                short tLenProcNm = extractShort(aUserSpaceBytes, tOffset);
                tOffset[0] = tOffsProcNm;
                String tProcNm = extractString(aUserSpaceBytes, tOffset, tLenProcNm);

                tSender = new UnitTestMessageSender(tPgmNm, tPgmLibNm, tModNm, tModLibNm, tProcNm, tSpecNb);
            } else {
                tSender = null;
            }

            UnitTestMessageReceiver tReceiver;
            if (tOffsRcvInf > 0) {
                tOffset[0] = tOffsRcvInf;
                short tlenReceiver = extractShort(aUserSpaceBytes, tOffset);
                String tPgmNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tPgmLibNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tModNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tModLibNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tSpecNb = extractString(aUserSpaceBytes, tOffset, 10);
                int tOffsProcNm = extractInt(aUserSpaceBytes, tOffset);
                short tLenProcNm = extractShort(aUserSpaceBytes, tOffset);
                tOffset[0] = tOffsProcNm;
                String tProcNm = extractString(aUserSpaceBytes, tOffset, tLenProcNm);

                tReceiver = new UnitTestMessageReceiver(tPgmNm, tPgmLibNm, tModNm, tModLibNm, tProcNm, tSpecNb);
            } else {
                tReceiver = null;
            }

            UnitTestCase testCase = new UnitTestCase(tTestCaseText);
            testCase.setOutcome(tOutcome);
            testCase.setStatistics(tLastRunDate, tExecutionTime);
            testCase.setAssertions(tNumAsserts);
            aTestSuite.addUnitTestCase(testCase);

            UnitTestCaseEvent testCaseEvent = new UnitTestCaseEvent();
            testCaseEvent.setOutcome(testCase.getOutcome().getId());
            testCaseEvent.setMessage(tExcpMsg);
            testCaseEvent.setMessageSender(tSender);
            testCaseEvent.setMessageReceiver(tReceiver);
            testCaseEvent.setExpected(null);
            testCaseEvent.setActual(null);

            if (tOffsCallStkE > 0 && tNumCallStkE > 0) {
                retrieveTestCaseCallStackV4(aUserSpaceBytes, tOffsCallStkE, tNumCallStkE, testCaseEvent, true);
            }

            testCase.addUnitTestCaseEvent(testCaseEvent);

            tOffset[0] = tOffsNextEntry;
        }
    }

    private void retrieveTestCaseCallStackV4(byte[] aUserSpaceBytes, int anOffsetCallStackEntries, int aNumCallStackEntries,
        UnitTestCaseEvent aTestCaseEvent, boolean isV4Extended) {

        int[] tOffset = { anOffsetCallStackEntries };

        for (int s = 0; s < aNumCallStackEntries; s++) {

            int tOffsNextEntry = extractInt(aUserSpaceBytes, tOffset);
            short tLenEntry = extractShort(aUserSpaceBytes, tOffset);
            String tPgmNm = extractString(aUserSpaceBytes, tOffset, 10);
            String tPgmLibNm = extractString(aUserSpaceBytes, tOffset, 10);
            String tModNm = extractString(aUserSpaceBytes, tOffset, 10);
            String tModLibNm = extractString(aUserSpaceBytes, tOffset, 10);
            String tSpecNb = extractString(aUserSpaceBytes, tOffset, 10);

            int tOffsProcNm = extractInt(aUserSpaceBytes, tOffset);
            short tLenProcNm = extractShort(aUserSpaceBytes, tOffset);

            String tSrcFile = extractString(aUserSpaceBytes, tOffset, CALL_STACK_SOURCE_FILE);
            String tSrcLibrary = extractString(aUserSpaceBytes, tOffset, CALL_STACK_SOURCE_LIBRARY);
            String tSrcMember = extractString(aUserSpaceBytes, tOffset, CALL_STACK_SOURCE_MEMBER);

            // Varying length portion of call stack entry (extension of V4
            // entry, 15.5.2025)
            String tSourceStreamFile = "";
            if (isV4Extended) {
                String tTypeOfSource = extractString(aUserSpaceBytes, tOffset, CALL_STACK_TYPE_OF_SOURCE).trim();
                if (TYPE_STMF.equals(tTypeOfSource)) {
                    int tOffsetSourceStreamFile = extractInt(aUserSpaceBytes, tOffset);
                    int tLengthSourceStreamFile = extractInt(aUserSpaceBytes, tOffset);
                    tOffset[0] = tOffsetSourceStreamFile;
                    tSourceStreamFile = extractString(aUserSpaceBytes, tOffset, tLengthSourceStreamFile).trim();
                }
            }

            tOffset[0] = tOffsProcNm;
            String tProcNm = extractString(aUserSpaceBytes, tOffset, tLenProcNm);

            UnitTestCallStackEntry tStackEntry;
            if (StringHelper.isNullOrEmpty(tSourceStreamFile)) {
                tStackEntry = new UnitTestCallStackEntry(tPgmNm, tPgmLibNm, tModNm, tModLibNm, tProcNm, tSpecNb, tSrcFile, tSrcLibrary, tSrcMember);
            } else {
                tStackEntry = new UnitTestCallStackEntry(tPgmNm, tPgmLibNm, tModNm, tModLibNm, tProcNm, tSpecNb, tSourceStreamFile);
            }

            aTestCaseEvent.addCallStackEntry(tStackEntry);

            tOffset[0] = tOffsNextEntry;
        }
    }

    private void retrieveTestCasesV5(byte[] aUserSpaceBytes, int aTotalLength, int anOffsetTestCases, int numTestCasesRtn, UnitTestSuite aTestSuite) {

        // @formatter:off
        /* 
         * Structure of test case entry: 
         *   
         * D tmpl_testCase_v5...
         * D                 DS            58    qualified template
         * D  offsNextEntry                10i 0
         * D  lenEntry                      5i 0
         * D  result                        1a
         * D  reserved_1                    1a
         * D  numAsserts                   10i 0
         * D  execTime                     20i 0
         * D  offsTestCaseText...
         * D                               10i 0
         * D  lenTestCaseText...
         * D                                5i 0
         * D  offsExcpMsg                  10i 0
         * D  lenExcpMsg                    5i 0
         * D  offsSndInf                   10i 0
         * D  lenSndInf                     5i 0
         * D  offsRcvInf                   10i 0
         * D  lenRcvInf                     5   i 0
         * D  offsCallStkE                 10i 0
         * D  numCallStkE                   5i 0
         * D  offsExpected                 10i 0
         * D  offsActual                   10i 0
         *   
         *   Length over all: 58
         */
        // @formatter:on

        int[] tOffset = { anOffsetTestCases };

        Date tLastRunDate = new Date();

        for (int i = 0; i < numTestCasesRtn; i++) {

            int tOffsNextEntry = extractInt(aUserSpaceBytes, tOffset);
            short tLenEntry = extractShort(aUserSpaceBytes, tOffset);

            String tOutcome = extractString(aUserSpaceBytes, tOffset, 1);
            String reserved_1 = extractString(aUserSpaceBytes, tOffset, 1);

            int tNumAsserts = extractInt(aUserSpaceBytes, tOffset);
            long tExecutionTime = extractLong(aUserSpaceBytes, tOffset);

            int tOffsTestCaseText = extractInt(aUserSpaceBytes, tOffset);
            short tLenTestCaseText = extractShort(aUserSpaceBytes, tOffset);

            int tOffsExcpMsg = extractInt(aUserSpaceBytes, tOffset);
            short tLenExcpMsg = extractShort(aUserSpaceBytes, tOffset);

            int tOffsSndInf = extractInt(aUserSpaceBytes, tOffset);
            short tLenSndInf = extractShort(aUserSpaceBytes, tOffset);

            int tOffsRcvInf = extractInt(aUserSpaceBytes, tOffset);
            short tLenRcvInf = extractShort(aUserSpaceBytes, tOffset);

            int tOffsCallStkE = extractInt(aUserSpaceBytes, tOffset);
            short tNumCallStkE = extractShort(aUserSpaceBytes, tOffset);

            int tOffsExtended = extractInt(aUserSpaceBytes, tOffset);
            int tOffsActual = extractInt(aUserSpaceBytes, tOffset);

            String tTestCaseText;
            if (tOffsTestCaseText > 0 && tLenTestCaseText > 0) {
                tOffset[0] = tOffsTestCaseText;
                tTestCaseText = extractString(aUserSpaceBytes, tOffset, tLenTestCaseText).trim();
            } else {
                tTestCaseText = EMPTY_STRING;
            }

            String tExcpMsg;
            if (tOffsExcpMsg > 0 && tLenExcpMsg > 0) {
                tOffset[0] = tOffsExcpMsg;
                tExcpMsg = extractString(aUserSpaceBytes, tOffset, tLenExcpMsg).trim();
            } else {
                tExcpMsg = EMPTY_STRING;
            }

            UnitTestMessageSender tSender;
            if (tOffsSndInf > 0) {
                tOffset[0] = tOffsSndInf;
                short tlenSender = extractShort(aUserSpaceBytes, tOffset);
                String tPgmNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tPgmLibNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tModNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tModLibNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tSpecNb = extractString(aUserSpaceBytes, tOffset, 10);
                int tOffsProcNm = extractInt(aUserSpaceBytes, tOffset);
                short tLenProcNm = extractShort(aUserSpaceBytes, tOffset);
                tOffset[0] = tOffsProcNm;
                String tProcNm = extractString(aUserSpaceBytes, tOffset, tLenProcNm);

                tSender = new UnitTestMessageSender(tPgmNm, tPgmLibNm, tModNm, tModLibNm, tProcNm, tSpecNb);
            } else {
                tSender = null;
            }

            UnitTestMessageReceiver tReceiver;
            if (tOffsRcvInf > 0) {
                tOffset[0] = tOffsRcvInf;
                short tlenReceiver = extractShort(aUserSpaceBytes, tOffset);
                String tPgmNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tPgmLibNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tModNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tModLibNm = extractString(aUserSpaceBytes, tOffset, 10);
                String tSpecNb = extractString(aUserSpaceBytes, tOffset, 10);
                int tOffsProcNm = extractInt(aUserSpaceBytes, tOffset);
                short tLenProcNm = extractShort(aUserSpaceBytes, tOffset);
                tOffset[0] = tOffsProcNm;
                String tProcNm = extractString(aUserSpaceBytes, tOffset, tLenProcNm);

                tReceiver = new UnitTestMessageReceiver(tPgmNm, tPgmLibNm, tModNm, tModLibNm, tProcNm, tSpecNb);
            } else {
                tReceiver = null;
            }

            UnitTestLogValue tLogValueExpected;
            if (tOffsExtended > 0) {
                tOffset[0] = tOffsExtended;
                short tExpectedLenEntry = extractShort(aUserSpaceBytes, tOffset);
                short tExpectedLen = extractShort(aUserSpaceBytes, tOffset);
                short tExpectedOrigLen = extractShort(aUserSpaceBytes, tOffset);
                int tExpectedOffsDataType = extractInt(aUserSpaceBytes, tOffset);
                short tExpectedLenDataType = extractShort(aUserSpaceBytes, tOffset);
                int tExpectedOffsAssertProc = extractInt(aUserSpaceBytes, tOffset);
                short tExpectedLenAssertProc = extractShort(aUserSpaceBytes, tOffset);
                String tExpectedIsTruncated = extractString(aUserSpaceBytes, tOffset, 1);
                int tExpectedOffsValue = extractInt(aUserSpaceBytes, tOffset);

                tOffset[0] = tExpectedOffsValue;
                String tExpectedValue = extractString(aUserSpaceBytes, tOffset, tExpectedLen);

                tOffset[0] = tExpectedOffsDataType;
                String tExpectedDataType = extractString(aUserSpaceBytes, tOffset, tExpectedLenDataType);

                tLogValueExpected = new UnitTestLogValue(tExpectedLen, tExpectedOrigLen, tExpectedDataType, tExpectedIsTruncated, tExpectedValue);
            } else {
                tLogValueExpected = null;
            }

            UnitTestLogValue tLogValueActual;
            if (tOffsActual > 0) {
                tOffset[0] = tOffsActual;
                short tActualLenEntry = extractShort(aUserSpaceBytes, tOffset);
                short tActualLen = extractShort(aUserSpaceBytes, tOffset);
                short tActualOrigLen = extractShort(aUserSpaceBytes, tOffset);
                int tActualOffsDataType = extractInt(aUserSpaceBytes, tOffset);
                short tActualLenDataType = extractShort(aUserSpaceBytes, tOffset);
                int tActualOffsAssertProc = extractInt(aUserSpaceBytes, tOffset);
                short tActualLenAssertProc = extractShort(aUserSpaceBytes, tOffset);
                String tActualIsTruncated = extractString(aUserSpaceBytes, tOffset, 1);
                int tActualOffsValue = extractInt(aUserSpaceBytes, tOffset);

                tOffset[0] = tActualOffsValue;
                String tActualValue = extractString(aUserSpaceBytes, tOffset, tActualLen);

                tOffset[0] = tActualOffsDataType;
                String tActualDataType = extractString(aUserSpaceBytes, tOffset, tActualLenDataType);

                tLogValueActual = new UnitTestLogValue(tActualLen, tActualOrigLen, tActualDataType, tActualIsTruncated, tActualValue);
            } else {
                tLogValueActual = null;
            }

            UnitTestCase testCase = new UnitTestCase(tTestCaseText);
            testCase.setOutcome(tOutcome);
            testCase.setStatistics(tLastRunDate, tExecutionTime);
            testCase.setAssertions(tNumAsserts);
            aTestSuite.addUnitTestCase(testCase);

            UnitTestCaseEvent testCaseEvent = new UnitTestCaseEvent();
            testCaseEvent.setOutcome(testCase.getOutcome().getId());
            testCaseEvent.setMessage(tExcpMsg);
            testCaseEvent.setMessageSender(tSender);
            testCaseEvent.setMessageReceiver(tReceiver);
            testCaseEvent.setExpected(tLogValueExpected);
            testCaseEvent.setActual(tLogValueActual);

            if (tOffsCallStkE > 0 && tNumCallStkE > 0) {
                retrieveTestCaseCallStackV4(aUserSpaceBytes, tOffsCallStkE, tNumCallStkE, testCaseEvent, true);
            }

            testCase.addUnitTestCaseEvent(testCaseEvent);

            tOffset[0] = tOffsNextEntry;
        }
    }

    private void retrieveTestCasesV6(byte[] aUserSpaceBytes, int aTotalLength, int anOffsetTestCases, int numTestCasesRtn, UnitTestSuite aTestSuite) {

        // @formatter:off
        /* 
         * Structure of test case entry: 
         *   
         * D tmpl_testCase_v6...
         * D                 DS            38    qualified template
         * D  offsNextEntry                10i 0
         * D  reserved_2                   10i 0   'seqNbr' up to version 6
         * D  reserved_0                    5i 0   'lenEntry' up to version 6
         * D  outcome                       1a
         * D  reserved_1                    1a
         * D  numAsserts                   10i 0
         * D  execTime                     20i 0
         * D  offsTestCaseText...
         * D                               10i 0
         * D  lenTestCaseText...
         * D                                5i 0
         * D  numTestCaseEvents...
         * D                               10i 0
         * D  offsTestCaseEvent...
         * D                               10i 0
         */
        // @formatter:on

        int[] tOffset = { anOffsetTestCases };

        Date tLastRunDate = new Date();

        for (int i = 0; i < numTestCasesRtn; i++) {

            int tOffsNextEntry = extractInt(aUserSpaceBytes, tOffset);
            // 'seqNbr' up to version 6, 'reserved_2' (always 0) since
            // version 7; not used
            int reserved_2 = extractInt(aUserSpaceBytes, tOffset);
            // 'lenEntry' up to version 6, 'reserved_0' (always 0) since
            // version 7; not used: the parser follows 'offsNextEntry'
            short reserved_0 = extractShort(aUserSpaceBytes, tOffset);

            int tOffsOutcome = tOffset[0];
            String tOutcome = extractString(aUserSpaceBytes, tOffset, 1);
            String reserved_1 = extractString(aUserSpaceBytes, tOffset, 1);

            int tNumAsserts = extractInt(aUserSpaceBytes, tOffset);
            long tExecutionTime = extractLong(aUserSpaceBytes, tOffset);

            int tOffsTestCaseText = extractInt(aUserSpaceBytes, tOffset);
            short tLenTestCaseText = extractShort(aUserSpaceBytes, tOffset);

            int tNumTestCaseEvents = extractInt(aUserSpaceBytes, tOffset);
            int tOffsFirstTestCaseEvent = extractInt(aUserSpaceBytes, tOffset);

            String tTestCaseText;
            if (tOffsTestCaseText > 0 && tLenTestCaseText > 0) {
                tOffset[0] = tOffsTestCaseText;
                tTestCaseText = extractString(aUserSpaceBytes, tOffset, tLenTestCaseText).trim();
            } else {
                tTestCaseText = EMPTY_STRING;
            }

            UnitTestCase testCase = new UnitTestCase(tTestCaseText);
            try {
                testCase.setOutcome(tOutcome);
            } catch (IllegalArgumentException e) {
                throw new InvalidUserSpaceException(tOutcome, FIELD_TEST_CASE_OUTCOME, tOffsOutcome, tTestCaseText, e);
            }
            testCase.setStatistics(tLastRunDate, tExecutionTime);
            testCase.setAssertions(tNumAsserts);
            aTestSuite.addUnitTestCase(testCase);

            // if (testCase.getOutcome() != Outcome.SUCCESS) {
            int tOffsTestCaseEvent = tOffsFirstTestCaseEvent;
            for (int x = 0; x < tNumTestCaseEvents; x++) {
                tOffsTestCaseEvent = retrieveTestCaseEventV6(aUserSpaceBytes, aTotalLength, testCase, tOffsTestCaseEvent);
            }
            // }

            tOffset[0] = tOffsNextEntry;
        }
    }

    private int retrieveTestCaseEventV6(byte[] aUserSpaceBytes, int aTotalLength, UnitTestCase testCase, int anOffsFirstTestCaseEvent) {

        // @formatter:off
        /*
         * Structure of test case event: 
         *
         * D tmpl_testCaseEvent_v6...
         * D                 DS            46    qualified template
         * D  outcome                       1a
         * D  logLevel                      1a
         * D  reserved_0                    5i 0   'lenEntry' up to version 6
         * D  offsNextEntry                10i 0
         * D  offsAssertProcNm...
         * D                               10i 0
         * D  lenAssertProcNm...
         * D                                5i 0
         * D  offsExcpMsg                  10i 0
         * D  lenExcpMsg                    5i 0
         * D  offsSndInf                   10i 0
         * D  lenSndInf                     5i 0
         * D  offsRcvInf                   10i 0
         * D  lenRcvInf                     5i 0
         * D  offsCallStkE                 10i 0
         * D  numCallStkE                   5i 0
         * D  offsExpected                 10i 0
         * D  offsActual                   10i 0
         */
        // @formatter:on

        int[] tOffset = { anOffsFirstTestCaseEvent };
        int[] tmpOffset = { 0 };

        String tOutcomeTestEvent = extractString(aUserSpaceBytes, tOffset, 1);
        // 'reserved_2' up to version 6, 'logLevel' of log events since
        // version 7
        String tLogLevel = extractString(aUserSpaceBytes, tOffset, 1);

        // 'lenEntry' up to version 6, 'reserved_0' (always 0) since version
        // 7; not used: the parser follows 'offsNextEntry'
        short reserved_0 = extractShort(aUserSpaceBytes, tOffset);
        int tOffsNextTestEvent = extractInt(aUserSpaceBytes, tOffset);

        int tOffsAssertProcNm = extractInt(aUserSpaceBytes, tOffset);
        short tLenAssertProcNm = extractShort(aUserSpaceBytes, tOffset);

        int tOffsExcpMsg = extractInt(aUserSpaceBytes, tOffset);
        short tLenExcpMsg = extractShort(aUserSpaceBytes, tOffset);

        int tOffsSndInf = extractInt(aUserSpaceBytes, tOffset);
        short tLenSndInf = extractShort(aUserSpaceBytes, tOffset);

        int tOffsRcvInf = extractInt(aUserSpaceBytes, tOffset);
        short tLenRcvInf = extractShort(aUserSpaceBytes, tOffset);

        int tOffsCallStkE = extractInt(aUserSpaceBytes, tOffset);
        short tNumCallStkE = extractShort(aUserSpaceBytes, tOffset);

        int tOffsExpected = extractInt(aUserSpaceBytes, tOffset);
        int tOffsActual = extractInt(aUserSpaceBytes, tOffset);

        String tAssertProcName;
        if (tOffsAssertProcNm > 0 && tLenAssertProcNm > 0) {
            tmpOffset[0] = tOffsAssertProcNm;
            tAssertProcName = extractString(aUserSpaceBytes, tmpOffset, tLenAssertProcNm).trim();
        } else {
            tAssertProcName = EMPTY_STRING;
        }

        String tExcpMsg;
        if (tOffsExcpMsg > 0 && tLenExcpMsg > 0) {
            tmpOffset[0] = tOffsExcpMsg;
            tExcpMsg = extractString(aUserSpaceBytes, tmpOffset, tLenExcpMsg).trim();
        } else {
            tExcpMsg = EMPTY_STRING;
        }

        UnitTestMessageSender tSender;
        if (tOffsSndInf > 0) {
            tmpOffset[0] = tOffsSndInf;
            short tlenSender = extractShort(aUserSpaceBytes, tmpOffset);
            String tPgmNm = extractString(aUserSpaceBytes, tmpOffset, 10);
            String tPgmLibNm = extractString(aUserSpaceBytes, tmpOffset, 10);
            String tModNm = extractString(aUserSpaceBytes, tmpOffset, 10);
            String tModLibNm = extractString(aUserSpaceBytes, tmpOffset, 10);
            String tSpecNb = extractString(aUserSpaceBytes, tmpOffset, 10);
            int tOffsProcNm = extractInt(aUserSpaceBytes, tmpOffset);
            short tLenProcNm = extractShort(aUserSpaceBytes, tmpOffset);
            tmpOffset[0] = tOffsProcNm;
            String tProcNm = extractString(aUserSpaceBytes, tmpOffset, tLenProcNm);

            tSender = new UnitTestMessageSender(tPgmNm, tPgmLibNm, tModNm, tModLibNm, tProcNm, tSpecNb);
        } else {
            tSender = null;
        }

        UnitTestMessageReceiver tReceiver;
        if (tOffsRcvInf > 0) {
            tmpOffset[0] = tOffsRcvInf;
            short tlenReceiver = extractShort(aUserSpaceBytes, tmpOffset);
            String tPgmNm = extractString(aUserSpaceBytes, tmpOffset, 10);
            String tPgmLibNm = extractString(aUserSpaceBytes, tmpOffset, 10);
            String tModNm = extractString(aUserSpaceBytes, tmpOffset, 10);
            String tModLibNm = extractString(aUserSpaceBytes, tmpOffset, 10);
            String tSpecNb = extractString(aUserSpaceBytes, tmpOffset, 10);
            int tOffsProcNm = extractInt(aUserSpaceBytes, tmpOffset);
            short tLenProcNm = extractShort(aUserSpaceBytes, tmpOffset);
            tmpOffset[0] = tOffsProcNm;
            String tProcNm = extractString(aUserSpaceBytes, tmpOffset, tLenProcNm);

            tReceiver = new UnitTestMessageReceiver(tPgmNm, tPgmLibNm, tModNm, tModLibNm, tProcNm, tSpecNb);
        } else {
            tReceiver = null;
        }

        UnitTestLogValue tLogValueExpected;
        if (tOffsExpected > 0) {
            tmpOffset[0] = tOffsExpected;
            short tExpectedLenEntry = extractShort(aUserSpaceBytes, tmpOffset);
            short tExpectedLen = extractShort(aUserSpaceBytes, tmpOffset);
            short tExpectedOrigLen = extractShort(aUserSpaceBytes, tmpOffset);
            int tExpectedOffsDataType = extractInt(aUserSpaceBytes, tmpOffset);
            short tExpectedLenDataType = extractShort(aUserSpaceBytes, tmpOffset);
            // int tExpectedOffsAssertProc = extractInt(aUserSpaceBytes,
            // tmpOffset);
            // short tExpectedLenAssertProc = extractShort(aUserSpaceBytes,
            // tmpOffset);
            String tExpectedIsTruncated = extractString(aUserSpaceBytes, tmpOffset, 1);
            int tExpectedOffsValue = extractInt(aUserSpaceBytes, tmpOffset);

            tmpOffset[0] = tExpectedOffsValue;
            String tExpectedValue = extractString(aUserSpaceBytes, tmpOffset, tExpectedLen);

            tmpOffset[0] = tExpectedOffsDataType;
            String tExpectedDataType = extractString(aUserSpaceBytes, tmpOffset, tExpectedLenDataType);

            // tmpOffset[0] = tExpectedOffsAssertProc;
            // String tExpectedAssertProc = extractString(aUserSpaceBytes,
            // tmpOffset, tExpectedLenAssertProc);

            tLogValueExpected = new UnitTestLogValue(tExpectedLen, tExpectedOrigLen, tExpectedDataType, tExpectedIsTruncated, tExpectedValue);
        } else {
            tLogValueExpected = null;
        }

        UnitTestLogValue tLogValueActual;
        if (tOffsActual > 0) {
            tmpOffset[0] = tOffsActual;
            short tActualLenEntry = extractShort(aUserSpaceBytes, tmpOffset);
            short tActualLen = extractShort(aUserSpaceBytes, tmpOffset);
            short tActualOrigLen = extractShort(aUserSpaceBytes, tmpOffset);
            int tActualOffsDataType = extractInt(aUserSpaceBytes, tmpOffset);
            short tActualLenDataType = extractShort(aUserSpaceBytes, tmpOffset);
            String tActualIsTruncated = extractString(aUserSpaceBytes, tmpOffset, 1);
            int tActualOffsValue = extractInt(aUserSpaceBytes, tmpOffset);

            tmpOffset[0] = tActualOffsValue;
            String tActualValue = extractString(aUserSpaceBytes, tmpOffset, tActualLen);

            tmpOffset[0] = tActualOffsDataType;
            String tActualDataType = extractString(aUserSpaceBytes, tmpOffset, tActualLenDataType);

            tLogValueActual = new UnitTestLogValue(tActualLen, tActualOrigLen, tActualDataType, tActualIsTruncated, tActualValue);
        } else {
            tLogValueActual = null;
        }

        UnitTestCaseEvent testCaseEvent = new UnitTestCaseEvent();
        try {
            testCaseEvent.setOutcome(tOutcomeTestEvent);
        } catch (IllegalArgumentException e) {
            throw new InvalidUserSpaceException(tOutcomeTestEvent, FIELD_TEST_CASE_EVENT_OUTCOME, anOffsFirstTestCaseEvent, testCase.getProcedure(),
                e);
        }
        if (testCaseEvent.isLogEvent()) {
            try {
                testCaseEvent.setLogLevel(tLogLevel);
            } catch (IllegalArgumentException e) {
                throw new InvalidUserSpaceException(tLogLevel, FIELD_TEST_CASE_EVENT_LOG_LEVEL, anOffsFirstTestCaseEvent + 1, testCase.getProcedure(),
                    e);
            }
        }
        testCaseEvent.setAssertProcName(tAssertProcName);
        testCaseEvent.setMessage(tExcpMsg);
        testCaseEvent.setMessageSender(tSender);
        testCaseEvent.setMessageReceiver(tReceiver);
        testCaseEvent.setExpected(tLogValueExpected);
        testCaseEvent.setActual(tLogValueActual);

        if (tOffsCallStkE > 0 && tNumCallStkE > 0) {
            retrieveTestCaseCallStackV4(aUserSpaceBytes, tOffsCallStkE, tNumCallStkE, testCaseEvent, true);
        }

        testCase.addUnitTestCaseEvent(testCaseEvent);

        return tOffsNextTestEvent;
    }

    private String extractString(byte[] aBuffer, int[] anOffset, int aLength) {
        String tValue = charConverter.byteArrayToString(aBuffer, anOffset[0], aLength);
        anOffset[0] = anOffset[0] + aLength;
        return tValue;
    }

    private long extractLong(byte[] aBuffer, int[] anOffset) {
        long tValue = longConv.toLong(aBuffer, anOffset[0]);
        anOffset[0] = anOffset[0] + longConv.getByteLength();
        return tValue;
    }

    private int extractInt(byte[] aBuffer, int[] anOffset) {
        int tValue = intConv.toInt(aBuffer, anOffset[0]);
        anOffset[0] = anOffset[0] + intConv.getByteLength();
        return tValue;
    }

    private short extractShort(byte[] aBuffer, int[] anOffset) {
        short tValue = shortConv.toShort(aBuffer, anOffset[0]);
        anOffset[0] = anOffset[0] + shortConv.getByteLength();
        return tValue;
    }
}
