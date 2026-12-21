**FREE
// ==========================================================================
//  iRPGUnit SelfTest - Test RMTRUNSRV.
// ==========================================================================
//  Copyright (c) 2026 iRPGUnit Project Team
//  All rights reserved. This program and the accompanying materials
//  are made available under the terms of the Common Public License v1.0
//  which accompanies this distribution, and is available at
//  http://www.eclipse.org/legal/cpl-v10.html
// ==========================================================================
// >>PRE-COMPILER<<
//   >>CRTCMD<<  RUCRTRPG TSTPGM(&LI/&OB) SRCFILE(&SL/&SF) SRCMBR(&SM);
//   >>IMPORTANT<<
//     >>PARM<<  BNDSRVPGM(&LI/RUMEMMGR);
//     >>PARM<<  BNDDIR(&LI/IRPGUNIT);
//     >>PARM<<  COPTION(*EVENTF);
//   >>END-IMPORTANT<<
//   >>EXECUTE<<
// >>END-PRE-COMPILER<<
// ==========================================================================

ctl-opt NoMain Option(*SrcStmt);

//----------------------------------------------------------------------
//   Imported Procedures
//----------------------------------------------------------------------

/copy qinclude,ASSERT
/copy qinclude,CALLSTACK
/copy qinclude,CMDRUNSRV
/copy qinclude,MEMMGR
/copy qinclude,RMTRUNSRV
/copy qinclude,TYPES_H
/copy qinclude,USRSPC
/copy qllist,llist_h

//----------------------------------------------------------------------
//   Type Templates
//----------------------------------------------------------------------

// Layout of the user space, version 6 and 7, as written by RMTRUNSRV and
// read by RPGUnitTestRunner of the plug-in.

dcl-ds header_t len(256) qualified template;
  length            int(10);
  version           int(10);
  testSuite         likeds(object_t);
  numRuns           int(10);
  numAsserts        int(10);
  numFailures       int(10);
  numErrors         int(10);
  offsFirstTestCase int(10);
  numTestCases      int(10);
  system            char(10);
  splf_name         char(10);
  splf_nbr          int(10);
  job_name          char(10);
  job_user          char(10);
  job_nbr           char(6);
  qSrcMbr           likeds(srcMbr_t);
  numTestCasesRtn   int(10);
  // Version 7 only, blank in version 6.
  numSkipped        int(10) pos(155);
end-ds;

dcl-ds testCase_t len(38) qualified template;
  offsNextEntry          int(10);
  reserved_2             int(10); // 'seqNbr' up to version 6, now always 0
  reserved_0             int(5); // 'lenEntry' up to version 6, now always 0
  outcome                char(1);
  reserved_1             char(1);
  numAsserts             int(10);
  execTimeMSecs          int(20);
  offsTestCaseText       int(10);
  lenTestCaseText        int(5);
  numTestCaseEvents      int(10);
  offsFirstTestCaseEvent int(10);
end-ds;

dcl-ds testCaseEvent_t len(46) qualified template;
  outcome          char(1);
  logLevel         char(1); // Version 7, log events only
  reserved_0       int(5);  // 'lenEntry' up to version 6, now always 0
  offsNextEntry    int(10);
  offsAssertProcNm int(10);
  lenAssertProcNm  int(5);
  offsExcpMsg      int(10);
  lenExcpMsg       int(5);
  offsSndInf       int(10);
  lenSndInf        int(5);
  offsRcvInf       int(10);
  lenRcvInf        int(5);
  offsCallStkE     int(10);
  numCallStkE      int(5);
  offsExpected     int(10);
  offsActual       int(10);
end-ds;

dcl-ds sender_t len(58) qualified template;
  lenEntry         int(5);
  qPgm             likeds(object_t);
  qMod             likeds(object_t);
  specNb           char(10);
  offsProcNm       int(10);
  lenProcNm        int(5);
end-ds;

//----------------------------------------------------------------------
//   Global Constants
//----------------------------------------------------------------------

dcl-c SENDER_PROC_NAME 'senderProcedureWithAVeryLongName';
dcl-c RECEIVER_PROC_NAME 'receiverProcedureWithAVeryLongName';

//----------------------------------------------------------------------
//   Global Variables
//----------------------------------------------------------------------

dcl-ds g_usrSpc likeds(object_t) inz;
dcl-s g_pUsrSpc pointer;

// Test suite, test suite name and result passed to fillUserSpace().
dcl-ds g_testSuite likeds(testSuite_t) inz;
dcl-ds g_testSuiteName likeds(object_t) inz;
dcl-ds g_testSuiteResult likeds(testSuiteResult_t) inz;

// Test case result added to g_testSuite.
dcl-ds g_testCaseResult likeds(testCaseResult_t) inz;

//----------------------------------------------------------------------
//   Setup & Tear Down
//----------------------------------------------------------------------

dcl-proc setup export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  g_usrSpc.nm = 'RMTRUNSRVT';
  g_usrSpc.lib = 'QTEMP';
  g_pUsrSpc = crtUsrSpc(g_usrSpc: 'iRPGUnit SelfTest - User Space of RMTRUNSRVT');

  clear g_testSuite;
  g_testSuite.testResults = MemMgr_createList('g_testSuite.testResults');

  g_testSuiteName.nm = 'RMTRUNSRVT';
  g_testSuiteName.lib = '*LIBL';

  clear g_testSuiteResult;
  clear g_testCaseResult;

end-proc;


dcl-proc teardown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testCaseResult likeds(testCaseResult_t) based(pTestCaseResult);
  dcl-s i int(10);

  // Test case results, that a test added without g_testCaseResult.
  for i = list_size(g_testSuite.testResults) downto 1;
    pTestCaseResult = list_get(g_testSuite.testResults: i - 1);
    if (testCaseResult.hTestEvents <> *null and
        testCaseResult.hTestEvents <> g_testCaseResult.hTestEvents);
      disposeTestResult(testCaseResult);
    endif;
  endfor;

  if (g_testCaseResult.hTestEvents <> *null);
    disposeTestResult(g_testCaseResult);
  endif;

  MemMgr_disposeList(g_testSuite.testResults: 'g_testSuite.testResults');

  monitor;
    runCmd('DLTUSRSPC USRSPC(' + %trim(g_usrSpc.lib) + '/' + %trim(g_usrSpc.nm) + ')');
  on-error;
    // Ignore errors
  endmon;

end-proc;

//----------------------------------------------------------------------
//   Tests
//----------------------------------------------------------------------

//----------------------------------------------------------------------
// The procedure names of sender and receiver of an error event are
// written completely, also if the message text is shorter.
//----------------------------------------------------------------------
dcl-proc test_errorEventProcedureNames export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds errorEvent likeds(runtimeErrorEvent_t) inz;

  dcl-ds testCaseEvent likeds(testCaseEvent_t) based(pTestCaseEvent);
  dcl-ds sender likeds(sender_t) based(pSender);
  dcl-ds receiver likeds(sender_t) based(pReceiver);

  // Setup.

  g_testCaseResult = initTestResult(TEST_CASE_ERROR: 'test_withError');

  clear errorEvent;
  errorEvent.outcome = TEST_CASE_ERROR;
  errorEvent.msg.id = 'CPF9898';
  errorEvent.msg.txt = 'X';
  errorEvent.msg.qSndStmt.procNm = SENDER_PROC_NAME;
  errorEvent.msg.qRcvStmt.procNm = RECEIVER_PROC_NAME;
  g_testCaseResult.lastErrorEvent =
    addErrorTestEvent(g_testCaseResult.hTestEvents: errorEvent);

  list_add(g_testSuite.testResults: %addr(g_testCaseResult): %size(g_testCaseResult));

  // Run.

  fillUserSpace(g_usrSpc: g_testSuite: g_testSuiteName: g_testSuiteResult: *on);

  // Check.

  pTestCaseEvent = getFirstTestCaseEvent(1);

  aEqual(TEST_CASE_ERROR: testCaseEvent.outcome);
  aEqual('X': getUsrSpcString(testCaseEvent.offsExcpMsg: testCaseEvent.lenExcpMsg));

  pSender = g_pUsrSpc + testCaseEvent.offsSndInf;
  aEqual(SENDER_PROC_NAME: getUsrSpcString(sender.offsProcNm: sender.lenProcNm));

  pReceiver = g_pUsrSpc + testCaseEvent.offsRcvInf;
  aEqual(RECEIVER_PROC_NAME: getUsrSpcString(receiver.offsProcNm: receiver.lenProcNm));

end-proc;


//----------------------------------------------------------------------
// All events of a test case are written, regardless of an earlier,
// aborted iteration of the event list (e.g. by writeTestReport()).
//----------------------------------------------------------------------
dcl-proc test_allEventsAfterAbortedIteration export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds successEvent likeds(testSuccessEvent_t) inz;
  dcl-ds testCase likeds(testCase_t) based(pTestCase);
  dcl-ds header likeds(header_t) based(pHeader);
  dcl-s pHeader pointer;
  dcl-s i int(10);

  // Setup: successful test case with 3 success events (no JUnit style).

  g_testCaseResult = initTestResult(TEST_CASE_SUCCESS: 'test_withSuccess');

  for i = 1 to 3;
    clear successEvent;
    successEvent.outcome = TEST_CASE_SUCCESS;
    successEvent.assertProc = 'aEqual';
    successEvent.logExpected.type = DT_STRING;
    successEvent.logExpected.value = 'a';
    successEvent.logExpected.length = 1;
    successEvent.logExpected.originalLength = 1;
    successEvent.logActual = successEvent.logExpected;
    successEvent.pCallstk = Callstack_alloc(0: 'successEvent.pCallstk');
    addSuccessTestEvent(g_testCaseResult.hTestEvents: successEvent);
  endfor;
  g_testCaseResult.assertCnt = 3;

  list_add(g_testSuite.testResults: %addr(g_testCaseResult): %size(g_testCaseResult));

  // Aborted iteration, as done by writeTestReport() for a successful
  // test case in non-JUnit style.
  list_resetIteration(g_testCaseResult.hTestEvents);
  list_getNext(g_testCaseResult.hTestEvents);
  list_getNext(g_testCaseResult.hTestEvents);

  // Run.

  fillUserSpace(g_usrSpc: g_testSuite: g_testSuiteName: g_testSuiteResult: *off);

  // Check.

  pHeader = g_pUsrSpc;
  iEqual(1: header.numTestCasesRtn);
  pTestCase = g_pUsrSpc + header.offsFirstTestCase;
  aEqual(TEST_CASE_SUCCESS: testCase.outcome);
  iEqual(3: testCase.numTestCaseEvents);

end-proc;

//----------------------------------------------------------------------
// An event without 'expected' and 'actual' value has the same length,
// also if its test case starts behind 64 KiB. addLogValue() returns
// offset 0 for an empty value; the length of the event must not grow
// by the 'lenEntry' read at offset 0, the header of the user space.
// The length is the distance to 'offsNextEntry'.
//----------------------------------------------------------------------
dcl-proc test_emptyLogValuesBehind64KiB export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-c NUM_TEST_CASES 40;
  dcl-c NUM_EVENTS 40;

  dcl-ds testCaseResult likeds(testCaseResult_t) inz;
  dcl-ds successEvent likeds(testSuccessEvent_t) inz;
  dcl-ds eventOfFirstTestCase likeds(testCaseEvent_t) based(pEventOfFirstTestCase);
  dcl-ds eventOfLastTestCase likeds(testCaseEvent_t) based(pEventOfLastTestCase);
  dcl-ds header likeds(header_t) based(pHeader);
  dcl-s pHeader pointer;
  dcl-s i int(10);
  dcl-s j int(10);

  // Setup: so many test cases with events without values, that the
  // last test case starts behind 64 KiB (no JUnit style).

  for i = 1 to NUM_TEST_CASES;
    testCaseResult = initTestResult(TEST_CASE_SUCCESS: 'test_' + %char(i));
    for j = 1 to NUM_EVENTS;
      clear successEvent;
      successEvent.outcome = TEST_CASE_SUCCESS;
      successEvent.assertProc = 'aEqual';
      successEvent.pCallstk = Callstack_alloc(0: 'successEvent.pCallstk');
      addSuccessTestEvent(testCaseResult.hTestEvents: successEvent);
    endfor;
    list_add(g_testSuite.testResults: %addr(testCaseResult): %size(testCaseResult));
  endfor;

  // Run.

  fillUserSpace(g_usrSpc: g_testSuite: g_testSuiteName: g_testSuiteResult: *off);

  // Check.

  pHeader = g_pUsrSpc;
  iEqual(NUM_TEST_CASES: header.numTestCasesRtn);

  pEventOfFirstTestCase = getFirstTestCaseEvent(1);
  pEventOfLastTestCase = getFirstTestCaseEvent(NUM_TEST_CASES);

  assert(pEventOfLastTestCase - g_pUsrSpc > 65536: 'The last test case must start behind 64 KiB.');

  iEqual(0: eventOfLastTestCase.offsExpected);
  iEqual(0: eventOfLastTestCase.offsActual);
  iEqual(0: eventOfLastTestCase.reserved_0);
  iEqual(%size(eventOfFirstTestCase) + %len('aEqual'):
         eventOfFirstTestCase.offsNextEntry - (pEventOfFirstTestCase - g_pUsrSpc));
  iEqual(%size(eventOfLastTestCase) + %len('aEqual'):
         eventOfLastTestCase.offsNextEntry - (pEventOfLastTestCase - g_pUsrSpc));

end-proc;


//----------------------------------------------------------------------
// The events of a test case may take more than 32767 bytes: the length
// of the test case is no int(5) any more ('reserved_0' = 0), the events
// follow each other, and the next test case starts behind the last one.
//----------------------------------------------------------------------
dcl-proc test_testCaseAbove32KiB export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-c NUM_EVENTS 1000;

  dcl-ds testCaseResult likeds(testCaseResult_t) inz;
  dcl-ds successEvent likeds(testSuccessEvent_t) inz;
  dcl-ds header likeds(header_t) based(pHeader);
  dcl-s pHeader pointer;
  dcl-ds testCase likeds(testCase_t) based(pTestCase);
  dcl-ds nextTestCase likeds(testCase_t) based(pNextTestCase);
  dcl-ds testCaseEvent likeds(testCaseEvent_t) based(pTestCaseEvent);
  dcl-s i int(10);
  dcl-s numEvents int(10);
  dcl-s offsNextEvent int(10);

  // Setup: a test case with 1000 events of 52 bytes, a second one with
  // one event (no JUnit style).

  testCaseResult = initTestResult(TEST_CASE_SUCCESS: 'test_many');
  for i = 1 to NUM_EVENTS;
    clear successEvent;
    successEvent.outcome = TEST_CASE_SUCCESS;
    successEvent.assertProc = 'aEqual';
    successEvent.pCallstk = Callstack_alloc(0: 'successEvent.pCallstk');
    addSuccessTestEvent(testCaseResult.hTestEvents: successEvent);
  endfor;
  list_add(g_testSuite.testResults: %addr(testCaseResult): %size(testCaseResult));

  testCaseResult = initTestResult(TEST_CASE_SUCCESS: 'test_next');
  clear successEvent;
  successEvent.outcome = TEST_CASE_SUCCESS;
  successEvent.assertProc = 'aEqual';
  successEvent.pCallstk = Callstack_alloc(0: 'successEvent.pCallstk');
  addSuccessTestEvent(testCaseResult.hTestEvents: successEvent);
  list_add(g_testSuite.testResults: %addr(testCaseResult): %size(testCaseResult));

  // Run.

  fillUserSpace(g_usrSpc: g_testSuite: g_testSuiteName: g_testSuiteResult: *off);

  // Check.

  pHeader = g_pUsrSpc;
  iEqual(2: header.numTestCasesRtn);

  pTestCase = g_pUsrSpc + header.offsFirstTestCase;
  iEqual(0: testCase.reserved_0);
  iEqual(NUM_EVENTS: testCase.numTestCaseEvents);

  numEvents = 0;
  offsNextEvent = testCase.offsFirstTestCaseEvent;
  for i = 1 to testCase.numTestCaseEvents;
    pTestCaseEvent = g_pUsrSpc + offsNextEvent;
    iEqual(0: testCaseEvent.reserved_0);
    numEvents += 1;
    offsNextEvent = testCaseEvent.offsNextEntry;
  endfor;

  iEqual(NUM_EVENTS: numEvents);
  assert(offsNextEvent - testCase.offsFirstTestCaseEvent > 32767:
         'The events must take more than 32767 bytes.');
  iEqual(offsNextEvent: testCase.offsNextEntry);

  pNextTestCase = g_pUsrSpc + testCase.offsNextEntry;
  iEqual(0: nextTestCase.reserved_0);
  iEqual(1: nextTestCase.numTestCaseEvents);

end-proc;


//----------------------------------------------------------------------
// 'numCallStkE' of an event is the number of its call stack entries,
// also when the user space is not empty where the event is written,
// e.g. blanks behind the path of a source stream file.
//----------------------------------------------------------------------
dcl-proc test_numCallStkEInDirtyUserSpace export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-c NUM_EVENTS 3;
  dcl-c NUM_ENTRIES 2;

  dcl-ds testCaseResult likeds(testCaseResult_t) inz;
  dcl-ds successEvent likeds(testSuccessEvent_t) inz;
  dcl-ds callstkEnt likeds(callStkEnt_t) inz;
  dcl-ds header likeds(header_t) based(pHeader);
  dcl-s pHeader pointer;
  dcl-ds testCase likeds(testCase_t) based(pTestCase);
  dcl-ds testCaseEvent likeds(testCaseEvent_t) based(pTestCaseEvent);
  dcl-ds stackEntry qualified based(pStackEntry);
    offsNextEntry int(10);
  end-ds;
  dcl-s usBytes char(16384) based(pUsBytes);
  dcl-s i int(10);
  dcl-s j int(10);
  dcl-s offsNextStackEntry int(10);

  // Setup: a user space full of blanks and a test case with events
  // with two call stack entries each (no JUnit style).

  pUsBytes = g_pUsrSpc;
  usBytes = *blanks;

  testCaseResult = initTestResult(TEST_CASE_SUCCESS: 'test_dirty');
  for i = 1 to NUM_EVENTS;
    clear successEvent;
    successEvent.outcome = TEST_CASE_SUCCESS;
    successEvent.assertProc = 'aEqual';
    successEvent.pCallstk = Callstack_alloc(NUM_ENTRIES: 'successEvent.pCallstk');
    for j = 1 to NUM_ENTRIES;
      clear callstkEnt;
      callstkEnt.qStmt.qPgm.nm = 'MY_SRVPGM';
      callstkEnt.qStmt.qMod.nm = 'MY_SRVPGM';
      callstkEnt.qStmt.procNm = 'myProc_' + %char(j);
      callstkEnt.qStmt.specNb = %char(j * 100);
      Callstack_addEntry(successEvent.pCallstk: callstkEnt);
    endfor;
    addSuccessTestEvent(testCaseResult.hTestEvents: successEvent);
  endfor;
  list_add(g_testSuite.testResults: %addr(testCaseResult): %size(testCaseResult));

  // Run.

  fillUserSpace(g_usrSpc: g_testSuite: g_testSuiteName: g_testSuiteResult: *off);

  // Check: the number of call stack entries, and the chain of the
  // entries ends at the next event.

  pHeader = g_pUsrSpc;
  pTestCase = g_pUsrSpc + header.offsFirstTestCase;
  iEqual(NUM_EVENTS: testCase.numTestCaseEvents);

  pTestCaseEvent = g_pUsrSpc + testCase.offsFirstTestCaseEvent;
  for i = 1 to NUM_EVENTS;
    iEqual(NUM_ENTRIES: testCaseEvent.numCallStkE);
    offsNextStackEntry = testCaseEvent.offsCallStkE;
    for j = 1 to NUM_ENTRIES;
      pStackEntry = g_pUsrSpc + offsNextStackEntry;
      offsNextStackEntry = stackEntry.offsNextEntry;
    endfor;
    iEqual(testCaseEvent.offsNextEntry: offsNextStackEntry);
    pTestCaseEvent = g_pUsrSpc + testCaseEvent.offsNextEntry;
  endfor;

end-proc;

//----------------------------------------------------------------------
// Version 7 writes the event of skip() with the outcome TEST_CASE_SKIPPED,
// the event of logInfo() with the outcome TEST_EVENT_LOG, and the number
// of skipped test cases in the header.
//----------------------------------------------------------------------
dcl-proc test_version7SkipAndLog export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds header likeds(header_t) based(pHeader);
  dcl-s pHeader pointer;
  dcl-ds testCase likeds(testCase_t) based(pTestCase);
  dcl-ds testCaseEvent likeds(testCaseEvent_t) based(pTestCaseEvent);

  addSkippedTestCase(LOG_EVENT_INFO);

  fillUserSpace(g_usrSpc: g_testSuite: g_testSuiteName: g_testSuiteResult: *off
                : LOG_LEVEL_DEBUG);
  pHeader = g_pUsrSpc;

  iEqual(7: header.version);
  iEqual(1: header.numSkipped);

  pTestCase = g_pUsrSpc + header.offsFirstTestCase;
  aEqual(TEST_CASE_SKIPPED: testCase.outcome);
  iEqual(2: testCase.numTestCaseEvents);

  pTestCaseEvent = getFirstTestCaseEvent(1);
  aEqual(TEST_EVENT_LOG: testCaseEvent.outcome);
  aEqual(LOG_EVENT_INFO: testCaseEvent.logLevel);
  aEqual('logInfo': getUsrSpcString(testCaseEvent.offsAssertProcNm
                                    : testCaseEvent.lenAssertProcNm));
  aEqual('Log message': getUsrSpcString(testCaseEvent.offsExcpMsg: testCaseEvent.lenExcpMsg));
  iEqual(0: testCaseEvent.offsExpected);
  iEqual(0: testCaseEvent.offsActual);

  pTestCaseEvent = g_pUsrSpc + testCaseEvent.offsNextEntry;
  aEqual(TEST_CASE_SKIPPED: testCaseEvent.outcome);
  aEqual('skip': getUsrSpcString(testCaseEvent.offsAssertProcNm
                                 : testCaseEvent.lenAssertProcNm));
  aEqual('Skipped': getUsrSpcString(testCaseEvent.offsExcpMsg: testCaseEvent.lenExcpMsg));
  iEqual(0: testCaseEvent.offsExpected);
  iEqual(0: testCaseEvent.offsActual);

end-proc;


//----------------------------------------------------------------------
// Without a log level the user space gets version 7 with all log
// events (*DEBUG), as RUPGMRMT called with 13 parameters.
//----------------------------------------------------------------------
dcl-proc test_version7WithoutLogLevel export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds header likeds(header_t) based(pHeader);
  dcl-s pHeader pointer;
  dcl-ds testCase likeds(testCase_t) based(pTestCase);

  addSkippedTestCase(LOG_EVENT_DEBUG);

  fillUserSpace(g_usrSpc: g_testSuite: g_testSuiteName: g_testSuiteResult: *off);
  pHeader = g_pUsrSpc;

  iEqual(7: header.version);
  iEqual(1: header.numSkipped);

  pTestCase = g_pUsrSpc + header.offsFirstTestCase;
  aEqual(TEST_CASE_SKIPPED: testCase.outcome);
  iEqual(2: testCase.numTestCaseEvents);

end-proc;


//----------------------------------------------------------------------
// Log events below the log level are not written.
//----------------------------------------------------------------------
dcl-proc test_version7LogLevel export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testCase likeds(testCase_t) based(pTestCase);
  dcl-ds header likeds(header_t) based(pHeader);
  dcl-s pHeader pointer;

  addSkippedTestCase(LOG_EVENT_DEBUG);

  fillUserSpace(g_usrSpc: g_testSuite: g_testSuiteName: g_testSuiteResult: *off
                : LOG_LEVEL_INFO);
  pHeader = g_pUsrSpc;

  pTestCase = g_pUsrSpc + header.offsFirstTestCase;
  iEqual(1: testCase.numTestCaseEvents);

end-proc;


//----------------------------------------------------------------------
// Version 7 writes more than the 512 KB of the user space created by
// the plug-in: the user space is extended.
//----------------------------------------------------------------------
dcl-proc test_version7Above512KB export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-c NUM_TEST_CASES 50;
  dcl-c NUM_EVENTS 100;

  dcl-ds testCaseResult likeds(testCaseResult_t) inz;
  dcl-ds logEvent likeds(testLogEvent_t) inz(*likeds);
  dcl-ds header likeds(header_t) based(pHeader);
  dcl-s pHeader pointer;
  dcl-ds testCaseEvent likeds(testCaseEvent_t) based(pTestCaseEvent);
  dcl-s filler char(80) inz(*all'x');
  dcl-s i int(10);
  dcl-s j int(10);

  for i = 1 to NUM_TEST_CASES;
    testCaseResult = initTestResult(TEST_CASE_SUCCESS: 'test_' + %char(i));
    for j = 1 to NUM_EVENTS;
      clear logEvent;
      logEvent.outcome = TEST_EVENT_LOG;
      logEvent.level = LOG_EVENT_INFO;
      logEvent.assertProc = 'logInfo';
      logEvent.msg = 'Log message ' + %char(i) + '.' + %char(j) + ' ' + filler;
      logEvent.pCallstk = Callstack_alloc(0: 'logEvent.pCallstk');
      addLogTestEvent(testCaseResult.hTestEvents: logEvent);
    endfor;
    list_add(g_testSuite.testResults: %addr(testCaseResult): %size(testCaseResult));
  endfor;

  fillUserSpace(g_usrSpc: g_testSuite: g_testSuiteName: g_testSuiteResult: *off
                : LOG_LEVEL_DEBUG);
  pHeader = g_pUsrSpc;

  assert(header.length > 524288: 'The user space must hold more than 512 KB, but holds: '
                                 + %char(header.length));
  iEqual(NUM_TEST_CASES: header.numTestCasesRtn);

  pTestCaseEvent = getFirstTestCaseEvent(NUM_TEST_CASES);
  aEqual('Log message ' + %char(NUM_TEST_CASES) + '.1 ' + filler
         : getUsrSpcString(testCaseEvent.offsExcpMsg: testCaseEvent.lenExcpMsg));

end-proc;

//----------------------------------------------------------------------
//   Helper Procedures
//----------------------------------------------------------------------

//----------------------------------------------------------------------
// Adds a skipped test case with a log event of the specified level and
// a skip event to g_testSuite.
//----------------------------------------------------------------------
dcl-proc addSkippedTestCase;
  dcl-pi *n extproc(*dclcase);
    level char(1) const;
  end-pi;

  dcl-ds logEvent likeds(testLogEvent_t) inz(*likeds);
  dcl-ds skipEvent likeds(testSkipEvent_t) inz(*likeds);

  g_testCaseResult = initTestResult(TEST_CASE_SKIPPED: 'test_skipped');

  logEvent.level = level;
  logEvent.assertProc = 'logInfo';
  logEvent.msg = 'Log message';
  logEvent.pCallstk = Callstack_alloc(0: 'logEvent.pCallstk');
  addLogTestEvent(g_testCaseResult.hTestEvents: logEvent);

  skipEvent.assertProc = 'skip';
  skipEvent.msg = 'Skipped';
  skipEvent.pCallstk = Callstack_alloc(0: 'skipEvent.pCallstk');
  addSkipTestEvent(g_testCaseResult.hTestEvents: skipEvent);

  list_add(g_testSuite.testResults: %addr(g_testCaseResult): %size(g_testCaseResult));

  g_testSuiteResult.runsCnt = 1;
  g_testSuiteResult.skippedCnt = 1;

end-proc;


//----------------------------------------------------------------------
// Returns a pointer to the first event of the n-th test case.
//----------------------------------------------------------------------
dcl-proc getFirstTestCaseEvent;
  dcl-pi *n pointer extproc(*dclcase);
    testCaseNbr int(10) const;
  end-pi;

  dcl-ds header likeds(header_t) based(pHeader);
  dcl-s pHeader pointer;
  dcl-ds testCase likeds(testCase_t) based(pTestCase);
  dcl-s i int(10);

  pHeader = g_pUsrSpc;
  assert(header.numTestCasesRtn >= testCaseNbr: 'Test case not found in user space.');

  pTestCase = g_pUsrSpc + header.offsFirstTestCase;
  for i = 2 to testCaseNbr;
    pTestCase = g_pUsrSpc + testCase.offsNextEntry;
  endfor;

  assert(testCase.numTestCaseEvents > 0: 'Test case has no events.');

  return g_pUsrSpc + testCase.offsFirstTestCaseEvent;

end-proc;


//----------------------------------------------------------------------
// Returns a string of the user space.
//----------------------------------------------------------------------
dcl-proc getUsrSpcString;
  dcl-pi *n varchar(1024) extproc(*dclcase);
    offset int(10) const;
    length int(10) const;
  end-pi;

  dcl-s data char(1024) based(pData);

  if (offset <= 0 or length <= 0);
    return '';
  endif;

  pData = g_pUsrSpc + offset;

  return %subst(data: 1: length);

end-proc;
