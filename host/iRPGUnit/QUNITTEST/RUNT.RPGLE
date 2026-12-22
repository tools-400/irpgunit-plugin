**FREE
// ==========================================================================
//  iRPGUnit SelfTest - Test RUN.
// ==========================================================================
//  Copyright (c) 2013-2019 iRPGUnit Project Team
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
/copy qinclude,OBJECT
/copy qinclude,PGMMSG
/copy qinclude,TYPES_H
/copy qinclude,TESTCASE
/copy qllist,LLIST_H

//----------------------------------------------------------------------
//   Constants
//----------------------------------------------------------------------

dcl-ds noSetUp likeds(Proc_t) inz;
dcl-ds noTearDown likeds(Proc_t) inz;

dcl-c TEST_CASE_INDEX 1;

//---------------------------------------------------------------------
//   Global Variables
//---------------------------------------------------------------------

// Execution trace (and its current index).
dcl-s g_execTrace char(256) dim(64);
dcl-s g_execTraceIdx int(10);
// Test procedure to call.
dcl-ds g_testProc likeds(Proc_t);
// Setup proc.
dcl-ds g_setupProc likeds(Proc_t);
// Tear down proc.
dcl-ds g_tearDownProc likeds(Proc_t);
// Result of a test case run.
dcl-ds g_result likeds(testCaseResult_t);

dcl-s setUpSuiteWasCalled ind;

dcl-s g_numListsExpected int(10);
dcl-s g_isValidateNumLists ind;

//----------------------------------------------------------------------
//   Program Status Data Structure
//----------------------------------------------------------------------

/copy qinclude,SDS

//----------------------------------------------------------------------
//   Test Definitions
//----------------------------------------------------------------------

dcl-ds g_qTestSuite likeds(object_t) inz;

dcl-proc setupSuite export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  g_qTestSuite.nm = 'TESTPGM02';
  g_qTestSuite.lib = 'QTEMP';

  if (TestSuite_isDirty(g_qTestSuite.nm: g_qTestSuite.lib));
    runCmd('RUCRTRPG TSTPGM(' + %trim(g_qTestSuite.lib) + '/' + %trim(g_qTestSuite.nm) + ') +
            SRCFILE(QTESTCASES) DLTSPLF(*YES)');
  endif;

  // Used by test_loadTestSuite...

  setUpSuiteWasCalled = *on;

end-proc;


dcl-proc setup export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  // Clear global variables.

  clear g_execTrace;
  g_execTraceIdx = 1;
  clear g_result;
  clear setUpSuiteWasCalled;
  clear g_testProc;

  g_isValidateNumLists = *off;

end-proc;


dcl-proc teardown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  if (g_isValidateNumLists);
    g_isValidateNumLists = *off;
    assertEqual(g_numListsExpected: MemMgr_getNumLists());
  endif;

end-proc;


dcl-proc test_runTestProc_successfulTest export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);

  // Execution.

  g_testProc.procPtr = %paddr(test_proc);
  g_testProc.procNm = 'test_proc';
  testResult = runTestProc(g_testProc: noSetUp: noTearDown);

  // Controls.

  aEqual('test_proc was called': g_execTrace(1));
  aEqual(TEST_CASE_SUCCESS: testResult.outcome);

on-exit;
  disposeTestResult(testResult);

end-proc;


dcl-proc test_runTestProc_failureInTest export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);
  dcl-ds abstractTestEvent likeds(abstractTestEvent_t) inz;

  dcl-ds callstkEnt likeds(callstkEnt_t) inz;

  dcl-ds testResultControl likeds(testResult);

  // -----------------------------
  // save current assertion status
  // -----------------------------
  saveAssertStatus();

  // Execution.

  g_testProc.procPtr = %paddr(test_fail);
  g_testProc.procNm = 'test_fail';

  testResult = runTestProc(g_testProc: noSetUp: noTearDown);

  abstractTestEvent = getLastTestEvent(testResult);

  // save test result before destroying it
  testResultControl = testResult;

  // destroy testResult to have a clean status
  disposeTestResult(testResult);

  // --------------------------------
  // restore current assertion status
  // --------------------------------
  restoreAssertStatus();

  // Controls.

  Callstack_resetIteration(abstractTestEvent.failure.pCallstk);
  Callstack_getNext(abstractTestEvent.failure.pCallstk: callstkEnt);

  aEqual('test_fail was called': g_execTrace(1));
  aEqual(TEST_CASE_FAILURE: testResultControl.outcome);
  aEqual('My Failure Message': abstractTestEvent.failure.msg);
  iEqual(1: callstkEnt.level);
  aEqual('test_fail': callstkEnt.qStmt.procNm);

end-proc;

dcl-proc getLastTestEvent;
  dcl-pi *n likeds(abstractTestEvent_t) extproc(*dclcase);
    testCaseResult likeds(testCaseResult_t) const;
  end-pi;

  dcl-ds abstractTestEvent likeds(abstractTestEvent_t) based(pAbstractTestEvent);

  pAbstractTestEvent = list_getLast(testCaseResult.hTestEvents);

  return abstractTestEvent;

end-proc;


dcl-proc test_runTestProc_errorInTest export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);
  dcl-ds errorEvent likeds(runtimeErrorEvent_t) inz;

  // Execution.

  g_testProc.procPtr = %paddr(test_error);
  g_testProc.procNm = 'test_error';
  testResult = runTestProc(g_testProc: noSetUp: noTearDown);

  // Controls.

  aEqual('test_error was called': g_execTrace(1));
  aEqual(TEST_CASE_ERROR: testResult.outcome);

  errorEvent = getErrorEvent(testResult.hTestEvents);
  aEqual('raiseError': errorEvent.msg.qSndStmt.procNm);

on-exit;
  disposeTestResult(testResult);

end-proc;


//----------------------------------------------------------------------
// A runtime error after a failed assertion, whose escape message has
// been monitored, must be reported as an error.
//----------------------------------------------------------------------
dcl-proc test_runTestProc_errAfterMonFail export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);
  dcl-ds lastTestEvent likeds(abstractTestEvent_t) based(pLastTestEvent);
  dcl-s outcome like(outcome_t);
  dcl-s lastOutcome like(outcome_t);
  dcl-s lastSndProc like(procNm_t);
  dcl-s isException ind inz(*off);

  // -----------------------------
  // save current assertion status
  // -----------------------------
  saveAssertStatus();

  // Execution.

  g_testProc.procPtr = %paddr(test_error_after_monitored_failure);
  g_testProc.procNm = 'test_error_after_monitored_failure';

  monitor;
    testResult = runTestProc(g_testProc: noSetUp: noTearDown);
  on-error;
    isException = *on;
  endmon;

  if (not isException);
    outcome = testResult.outcome;
    // The list entry has the size of the event type,
    // hence access it with a based data structure.
    pLastTestEvent = list_getLast(testResult.hTestEvents);
    lastOutcome = lastTestEvent.outcome;
    if (lastOutcome = TEST_CASE_ERROR);
      lastSndProc = lastTestEvent.error.msg.qSndStmt.procNm;
    endif;
    disposeTestResult(testResult);
  endif;

  // --------------------------------
  // restore current assertion status
  // --------------------------------
  restoreAssertStatus();

  // Controls.

  assert(not isException: 'runTestProc() must not raise an exception');
  aEqual(TEST_CASE_ERROR: outcome);
  aEqual(TEST_CASE_ERROR: lastOutcome);
  aEqual('raiseError': lastSndProc);

end-proc;


//----------------------------------------------------------------------
// Same as test_runTestProc_errAfterMonFail(), but with a successful
// assertion between the monitored failure and the runtime error.
//----------------------------------------------------------------------
dcl-proc test_runTestProc_errAfterMonSucc export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);
  dcl-ds lastTestEvent likeds(abstractTestEvent_t) based(pLastTestEvent);
  dcl-s outcome like(outcome_t);
  dcl-s lastOutcome like(outcome_t);
  dcl-s lastSndProc like(procNm_t);
  dcl-s isException ind inz(*off);

  // -----------------------------
  // save current assertion status
  // -----------------------------
  saveAssertStatus();

  // Execution.

  g_testProc.procPtr = %paddr(test_error_after_monitored_failure_and_success);
  g_testProc.procNm = 'test_error_after_monitored_failure_and_success';

  monitor;
    testResult = runTestProc(g_testProc: noSetUp: noTearDown);
  on-error;
    isException = *on;
  endmon;

  if (not isException);
    outcome = testResult.outcome;
    // The list entry has the size of the event type,
    // hence access it with a based data structure.
    pLastTestEvent = list_getLast(testResult.hTestEvents);
    lastOutcome = lastTestEvent.outcome;
    if (lastOutcome = TEST_CASE_ERROR);
      lastSndProc = lastTestEvent.error.msg.qSndStmt.procNm;
    endif;
    disposeTestResult(testResult);
  endif;

  // --------------------------------
  // restore current assertion status
  // --------------------------------
  restoreAssertStatus();

  // Controls.

  assert(not isException: 'runTestProc() must not raise an exception');
  aEqual(TEST_CASE_ERROR: outcome);
  aEqual(TEST_CASE_ERROR: lastOutcome);
  aEqual('raiseError': lastSndProc);

end-proc;


//----------------------------------------------------------------------
// The escape message of an iRPGUnit API (CPF9897, sent by module
// PGMMSG) after a failed assertion, whose escape message has been
// monitored, must be reported as an error.
//----------------------------------------------------------------------
dcl-proc test_runTestProc_apiErrAfterMonFail export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);
  dcl-ds lastTestEvent likeds(abstractTestEvent_t) based(pLastTestEvent);
  dcl-s outcome like(outcome_t);
  dcl-s lastOutcome like(outcome_t);
  dcl-s isException ind inz(*off);

  // -----------------------------
  // save current assertion status
  // -----------------------------
  saveAssertStatus();

  // Execution.

  g_testProc.procPtr = %paddr(test_api_error_after_monitored_failure);
  g_testProc.procNm = 'test_api_error_after_monitored_failure';

  monitor;
    testResult = runTestProc(g_testProc: noSetUp: noTearDown);
  on-error;
    isException = *on;
  endmon;

  if (not isException);
    outcome = testResult.outcome;
    // The list entry has the size of the event type,
    // hence access it with a based data structure.
    pLastTestEvent = list_getLast(testResult.hTestEvents);
    lastOutcome = lastTestEvent.outcome;
    disposeTestResult(testResult);
  endif;

  // --------------------------------
  // restore current assertion status
  // --------------------------------
  restoreAssertStatus();

  // Controls.

  assert(not isException: 'runTestProc() must not raise an exception');
  aEqual(TEST_CASE_ERROR: outcome);
  aEqual(TEST_CASE_ERROR: lastOutcome);

end-proc;


//----------------------------------------------------------------------
// A successful assertion in the ON-EXIT section of a test, that has
// been ended by a failed assertion, must not change the failure into
// an error.
//----------------------------------------------------------------------
dcl-proc test_runTestProc_onExitAfterFailure export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);
  dcl-ds failureEvent likeds(abstractTestEvent_t) based(pFailureEvent);
  dcl-s outcome like(outcome_t);
  dcl-s lastFailureEvent int(10);
  dcl-s failureOutcome like(outcome_t);
  dcl-s isConfirmed ind inz(*off);
  dcl-s isException ind inz(*off);

  // -----------------------------
  // save current assertion status
  // -----------------------------
  saveAssertStatus();

  // Execution.

  g_testProc.procPtr = %paddr(test_successful_assertion_in_on_exit);
  g_testProc.procNm = 'test_successful_assertion_in_on_exit';

  monitor;
    testResult = runTestProc(g_testProc: noSetUp: noTearDown);
  on-error;
    isException = *on;
  endmon;

  if (not isException);
    outcome = testResult.outcome;
    lastFailureEvent = testResult.lastFailureEvent;
    if (lastFailureEvent > 0);
      // The list entry has the size of the event type,
      // hence access it with a based data structure.
      pFailureEvent = list_get(testResult.hTestEvents: lastFailureEvent - 1);
      failureOutcome = failureEvent.outcome;
      isConfirmed = failureEvent.failure.isConfirmed;
    endif;
    disposeTestResult(testResult);
  endif;

  // --------------------------------
  // restore current assertion status
  // --------------------------------
  restoreAssertStatus();

  // Controls.

  assert(not isException: 'runTestProc() must not raise an exception');
  aEqual(TEST_CASE_FAILURE: outcome);
  iEqual(1: lastFailureEvent);
  aEqual(TEST_CASE_FAILURE: failureOutcome);
  assert(isConfirmed: 'The failure event must be confirmed.');

end-proc;


dcl-proc test_runTestProc_withSetup export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);

  // Execution.

  g_testProc.procPtr = %paddr(test_proc);
  g_testProc.procNm = 'test_proc';

  g_setupProc.procPtr = %paddr(setup_proc);
  g_setupProc.procNm = 'setup_proc';

  testResult = runTestProc(g_testProc: g_setupProc: noTearDown);

  // Controls.

  aEqual('setup_proc was called': g_execTrace(1));
  aEqual('test_proc was called': g_execTrace(2));
  aEqual(TEST_CASE_SUCCESS: testResult.outcome);

on-exit;
  disposeTestResult(testResult);

end-proc;


dcl-proc test_runTestProc_errorInSetup export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);
  dcl-ds errorEvent likeds(runtimeErrorEvent_t) inz;

  // Execution.

  monitor;

    g_testProc.procPtr = %paddr(test_proc);
    g_testProc.procNm = 'test_proc';

    g_setupProc.procPtr = %paddr(setup_with_error);
    g_setupProc.procNm = 'setup_with_error';

    testResult = runTestProc(g_testProc: g_setupProc: noTearDown);
  on-error;
    fail('runTestProc should not raise an error');
  endmon;

  // Controls.

  aEqual('setup_with_error was called': g_execTrace(1));
  aEqual(*blank: g_execTrace(2)); // test_proc not called.
  aEqual(TEST_CASE_ERROR: testResult.outcome);

  errorEvent = getErrorEvent(testResult.hTestEvents);
  aEqual('raiseError': errorEvent.msg.qSndStmt.procNm);

on-exit;
  disposeTestResult(testResult);

end-proc;


dcl-proc test_runTestProc_withTearDown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);

  // Execution.

  g_testProc.procPtr = %paddr(test_proc);
  g_testProc.procNm = 'test_proc';

  g_tearDownProc.procPtr = %paddr(tearDown_proc);
  g_tearDownProc.procNm = 'tearDown_proc';

  testResult = runTestProc(g_testProc: noSetUp: g_tearDownProc);

  // Controls.

  aEqual('test_proc was called': g_execTrace(1));
  aEqual('tearDown_proc was called': g_execTrace(2));
  aEqual(TEST_CASE_SUCCESS: testResult.outcome);

on-exit;
  disposeTestResult(testResult);

end-proc;


dcl-proc test_runTestProc_errorInTearDown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);
  dcl-ds errorEvent likeds(runtimeErrorEvent_t) inz;

  // Execution.

  monitor;

    g_testProc.procPtr = %paddr(test_proc);
    g_testProc.procNm = 'test_proc';

    g_tearDownProc.procPtr = %paddr(tearDown_with_error);
    g_tearDownProc.procNm = 'tearDown_with_error';

    testResult = runTestProc(g_testProc: noSetUp: g_tearDownProc);
  on-error;
    fail('runTestProc should not raise an error');
  endmon;

  // Controls.

  aEqual('test_proc was called': g_execTrace(1));
  aEqual('tearDown_with_error was called': g_execTrace(2));
  aEqual(TEST_CASE_ERROR: testResult.outcome);

  errorEvent = getErrorEvent(testResult.hTestEvents);
  aEqual('raiseError': errorEvent.msg.qSndStmt.procNm);

on-exit;
  disposeTestResult(testResult);

end-proc;


dcl-proc test_runTestProc_tearDownAfterFailureInTest export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);

  dcl-ds testResultControl likeds(testResult);

  // -----------------------------
  // save current assertion status
  // -----------------------------
  saveAssertStatus();

  // Execution.

  g_testProc.procPtr = %paddr(test_fail);
  g_testProc.procNm = 'test_fail';

  g_tearDownProc.procPtr = %paddr(tearDown_proc);
  g_tearDownProc.procNm = 'tearDown_proc';

  testResult = runTestProc(g_testProc: noSetUp: g_tearDownProc);

  // save test result before destroying it
  testResultControl = testResult;

  // destroy testResult to have a clean status
  disposeTestResult(testResult);

  // --------------------------------
  // restore current assertion status
  // --------------------------------
  restoreAssertStatus();

  // Controls.

  aEqual('test_fail was called': g_execTrace(1));
  aEqual('tearDown_proc was called': g_execTrace(2));
  aEqual(TEST_CASE_FAILURE: testResultControl.outcome);

end-proc;


dcl-proc test_runTestProc_tearDownAfterErrorInSetup export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);
  dcl-ds errorEvent likeds(runtimeErrorEvent_t) inz;

  // Execution.

  monitor;
    g_testProc.procPtr = %paddr(test_proc);
    g_testProc.procNm = 'test_proc';

    g_setupProc.procPtr = %paddr(setup_with_error);
    g_setupProc.procNm = 'setup_with_error';

    g_tearDownProc.procPtr = %paddr(tearDown_proc);
    g_tearDownProc.procNm = 'tearDown_proc';

    testResult = runTestProc(g_testProc: g_setupProc: g_tearDownProc);
  on-error;
     fail('runTestProc should not raise an error');
  endmon;

  // Controls.

  aEqual('setup_with_error was called': g_execTrace(1));
  // test_proc not called.
  aEqual('tearDown_proc was called': g_execTrace(2));
  aEqual(TEST_CASE_ERROR: testResult.outcome);

  errorEvent = getErrorEvent(testResult.hTestEvents);
  aEqual('raiseError': errorEvent.msg.qSndStmt.procNm);

on-exit;
  disposeTestResult(testResult);

end-proc;


//----------------------------------------------------------------------
// A test case, that ends the run, e.g. by an abort, must not leave its
// result allocated. In a named activation group it would stay there.
//----------------------------------------------------------------------
dcl-proc test_runTestProc_abortedTest export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testResult likeds(testCaseResult_t);
  dcl-s numListsBefore int(10);
  dcl-s numAllocsBefore int(10);
  dcl-s numListsAfter int(10);
  dcl-s numAllocsAfter int(10);
  dcl-s isException ind inz(*off);

  // -----------------------------
  // save current assertion status
  // -----------------------------
  saveAssertStatus();

  // Execution.

  numListsBefore = MemMgr_getNumLists();
  numAllocsBefore = MemMgr_getNumAllocs();

  g_testProc.procPtr = %paddr(test_abort_run);
  g_testProc.procNm = 'test_abort_run';

  monitor;
    testResult = runTestProc(g_testProc: noSetUp: noTearDown);
  on-error;
    isException = *on;
  endmon;

  if (not isException);
    disposeTestResult(testResult);
  endif;

  // --------------------------------
  // restore current assertion status
  // --------------------------------
  restoreAssertStatus();

  // Before the controls: each successful assertion allocates a call stack.
  numListsAfter = MemMgr_getNumLists();
  numAllocsAfter = MemMgr_getNumAllocs();

  // Controls.

  assert(isException: 'The escape message must end runTestProc()');
  iEqual(numListsBefore: numListsAfter);
  iEqual(numAllocsBefore: numAllocsAfter);

end-proc;


dcl-proc test_loadTestSuite export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds srvPgm likeds(Object_t);
  dcl-ds testSuite likeds(TestSuite_t);

  // Setup.

  setUpSuiteWasCalled = *off;
  srvPgm.nm  = sds.pgmName;
  srvPgm.lib = sds.pgmLib;

  // Execution.

  testSuite = loadTestSuite(srvPgm);

  // Controls.

  assert(setUpSuiteWasCalled = *off: 'setUpSuite called by loadTestSuite');
  aEqual('setupSuite': testSuite.setUpSuite.procNm);
  assert(%paddr(setUpSuite) = testSuite.setUpSuite.procPtr: 'Wrong SetUpSuite procedure pointer');
  aEqual('setup': testSuite.setUp.procNm);
  assert(%paddr(setUp) = testSuite.setUp.procPtr: 'Wrong SetUp procedure pointer');

on-exit;
  rclTestSuite(testSuite);

end-proc;


dcl-proc test_runTest_successfulTest export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(TestSuite_t) inz;
  dcl-ds testCase dim(1) likeds(Proc_t) based(testSuite.testList);
  dcl-ds testResult likeds(testCaseResult_t);


  // Setup.

  testSuite = crtTestSuite(g_qTestSuite);

  // ensure the test suite has at least 1 test procedure
  if (not (testSuite.testCasesCnt >= 1));
    snd-msg *escape 'Test suite must have at least 1 test case.';
  endif;


  // set number of test cases to 1 and override the test case
  testSuite.testCasesCnt = 1;
  testCase(TEST_CASE_INDEX).procNm  = 'test_proc' ;
  testCase(TEST_CASE_INDEX).procPtr = %paddr(test_proc);

  // Execution.

  testResult = runTestCase(testSuite: TEST_CASE_INDEX);

  // Controls.

  aEqual(TEST_CASE_SUCCESS: testResult.outcome);

on-exit;
  rclTestSuite(testSuite);

end-proc;


dcl-proc test_runTest_failureInTest export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(TestSuite_t) inz;
  dcl-ds testCase dim(1) likeds(Proc_t) based(testSuite.testList);
  dcl-ds testResult likeds(testCaseResult_t);

  dcl-ds testResultControl likeds(testResult);

  // -----------------------------
  // save current assertion status
  // -----------------------------
  saveAssertStatus();

  // Setup.

  testSuite = crtTestSuite(g_qTestSuite);

  // ensure the test suite has at least 1 test procedure
  if (not (testSuite.testCasesCnt >= 1));
    snd-msg *escape 'Test suite must have at least 1 test case.';
  endif;

  // set number of test cases to 1 and override the test case
  testSuite.testCasesCnt = 1;
  testCase(TEST_CASE_INDEX).procNm = 'test_fail' ;
  testCase(TEST_CASE_INDEX).procPtr = %paddr(test_fail);

  // Execution.

  testResult = runTestCase(testSuite: TEST_CASE_INDEX);

  // save test result before destroying it
  testResultControl = testResult;

  // destroy testResult to have a clean status
  rclTestSuite(testSuite); // includes calling disposeTestResult()

  // --------------------------------
  // restore current assertion status
  // --------------------------------
  restoreAssertStatus();

  // Controls.

  aEqual(TEST_CASE_FAILURE: testResultControl.outcome);

end-proc;


dcl-proc test_runTest_withSetupAndTearDown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(TestSuite_t) inz;
  dcl-ds testResult likeds(testCaseResult_t) inz;
  dcl-ds testCase dim(1) likeds(Proc_t) based(testSuite.testList);

  dcl-ds testResultControl likeds(testResult);

  // -----------------------------
  // save current assertion status
  // -----------------------------
  saveAssertStatus();

  // Setup.

  testSuite = crtTestSuite(g_qTestSuite);

  testSuite.setUp.procNm = 'setup_proc';
  testSuite.setUp.procPtr = %paddr(setup_proc);

  // ensure the test suite has at least 1 test procedure
  if (not (testSuite.testCasesCnt >= 1));
    snd-msg *escape 'Test suite must have at least 1 test case.';
  endif;

  // set number of test cases to 1 and override the test case
  testSuite.testCasesCnt = 1;
  testCase(TEST_CASE_INDEX).procNm  = 'test_proc' ;
  testCase(TEST_CASE_INDEX).procPtr = %paddr(test_proc);

  testSuite.tearDown.procNm = 'tearDown_proc';
  testSuite.tearDown.procPtr = %paddr(tearDown_proc);

  // Execution.

  testResult = runTestCase(testSuite: TEST_CASE_INDEX);

  // save test result before destroying it
  testResultControl = testResult;

  // destroy testResult to have a clean status
  rclTestSuite(testSuite); // includes calling disposeTestResult()

  // --------------------------------
  // restore current assertion status
  // --------------------------------
  restoreAssertStatus();

  // Controls.

  // Should return 2 lists created.
  // Validate that in teardown().
  g_numListsExpected = MemMgr_getNumLists();
  g_isValidateNumLists = *on;

  aEqual('setup_proc was called': g_execTrace(1));
  aEqual('test_proc was called': g_execTrace(2));
  aEqual('tearDown_proc was called': g_execTrace(3));

end-proc;


dcl-proc test_runTest_ignoreAssertFailure export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(TestSuite_t) inz;
  dcl-ds testCase dim(1) likeds(Proc_t) based(testSuite.testList);
  dcl-ds testResult likeds(testCaseResult_t);

  dcl-ds testResultControl likeds(testResult);

  // -----------------------------
  // save current assertion status
  // -----------------------------
  saveAssertStatus();

  // Setup.

  testSuite = crtTestSuite(g_qTestSuite);

  // ensure the test suite has at least 1 test procedure
  if (not (testSuite.testCasesCnt >= 1));
    snd-msg *escape 'Test suite must have at least 1 test case.';
  endif;

  // set number of test cases to 1 and override the test case
  testSuite.testCasesCnt = 1;
  testCase(TEST_CASE_INDEX).procNm  = 'test_ignore_assert_error' ;
  testCase(TEST_CASE_INDEX).procPtr = %paddr(test_ignore_assert_error);


  testResult = runTestCase(testSuite: TEST_CASE_INDEX);

  // save test result before destroying it
  testResultControl = testResult;

  // destroy testResult to have a clean status
  rclTestSuite(testSuite); // includes calling disposeTestResult()

  // --------------------------------
  // restore current assertion status
  // --------------------------------
  restoreAssertStatus();

  // Controls.

  aEqual(TEST_CASE_SUCCESS: testResultControl.outcome);

end-proc;


dcl-proc test_crtTestSuite export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(TestSuite_t) inz;

  testSuite = crtTestSuite(g_qTestSuite);

  assertEqual('TESTPGM02': testSuite.qName.nm);
  assertEqual('QTEMP': testSuite.qName.lib);

  assert(testSuite.setupSuite.procPtr = *null);
  assert(testSuite.setup.procPtr = *null);
  assert(testSuite.tearDownSuite.procPtr = *null);
  assert(testSuite.tearDown.procPtr = *null);

  assertEqual(0: list_size(testSuite.testResults));

on-exit;
  rclTestSuite(testSuite);

end-proc;


dcl-proc test_rclTestSuite_blankTestSuite export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(TestSuite_t) inz;

  testSuite = crtTestSuite(g_qTestSuite);

  monitor;
    rclTestSuite(testSuite);
  on-error;
    fail('rclTestSuite should tolerate a blank test suite');
  endmon;

end-proc;


dcl-proc test_rclTestSuite export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuit4 likeds(TestSuite_t) inz;

  clear testSuit4;

  testSuit4 = crtTestSuite(g_qTestSuite);
  rclTestSuite(testSuit4);

  assert(testSuit4.testList = *null: 'Test list not deallocated');

end-proc;


dcl-proc test_rclTestSuite_withTearDownSuite export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testSuite likeds(TestSuite_t) inz;

  testSuite = crtTestSuite(g_qTestSuite);

  testSuite.tearDownSuite.procPtr = %paddr(tearDownSuite_success);

  assert(*blank = g_execTrace(1): 'Should not have called tearDownSuite');

on-exit;
  rclTestSuite(testSuite);

end-proc;


//----------------------------------------------------------------------
//   Support Procedure Definitions
//----------------------------------------------------------------------

dcl-proc raiseError;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s zero int(10) inz(0);


  zero = 1 / zero;

  end-proc;


  dcl-proc setup_proc;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('setup_proc');

end-proc;


dcl-proc setup_with_error;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('setup_with_error');
  raiseError();

end-proc;


dcl-proc tearDown_proc;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('tearDown_proc');

end-proc;


dcl-proc tearDown_with_error;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('tearDown_with_error');
  raiseError();

end-proc;


dcl-proc tearDownSuite_success;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('tearDownSuite_success');

end-proc;


dcl-proc test_error;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('test_error');
  raiseError();

end-proc;


dcl-proc test_fail;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('test_fail');
  fail('My Failure Message');

end-proc;


dcl-proc test_proc;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('test_proc');

end-proc;


dcl-proc test_error_after_monitored_failure;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('test_error_after_monitored_failure');

  monitor;
    aEqual('a': 'b');
  on-error;
    // Expected failure, ignored.
  endmon;

  raiseError();

end-proc;


dcl-proc test_error_after_monitored_failure_and_success;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('test_error_after_monitored_failure_and_success');

  monitor;
    aEqual('a': 'b');
  on-error;
    // Expected failure, ignored.
  endmon;

  aEqual('a': 'a');

  raiseError();

end-proc;


dcl-proc test_api_error_after_monitored_failure;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('test_api_error_after_monitored_failure');

  monitor;
    aEqual('a': 'b');
  on-error;
    // Expected failure, ignored.
  endmon;

  // Parameter error: *EMPTY together with a message text.
  assertMessageQueueContains('RUNT': 'QTEMP': '*EMPTY': 'x': *omit
                             : %timestamp());

end-proc;


dcl-proc test_successful_assertion_in_on_exit;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('test_successful_assertion_in_on_exit');

  aEqual('a': 'b');

on-exit;
  aEqual('a': 'a');

end-proc;


dcl-proc test_ignore_assert_error;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  traceCall('test_ignore_assert_error');

  callp(E) assert(*off : 'FAILURE: ignored');  // continue on error

end-proc;


dcl-proc test_abort_run;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  // A success event, whose call stack is allocated.
  aEqual('a': 'a');

  // Ends the run past the monitor of runProc(), like an abort.
  sndEscapeMsgToProcedure('Run aborted': 'test_runTestProc_abortedTest');

end-proc;


dcl-proc traceCall;
  dcl-pi *n extproc(*dclcase);
    procNm   varchar(64) const;
  end-pi;

  g_execTrace(g_execTraceIdx) = procNm + ' was called';
  g_execTraceIdx += 1;

end-proc;

dcl-proc getErrorEvent;
  dcl-pi *n likeds(runtimeErrorEvent_t) extproc('*dclcase');
    hTestEvents pointer const;
  end-pi;

  dcl-ds runtimeErrorEvent likeds(runtimeErrorEvent_t) based(pRuntimeErrorEvent);

  list_abortIteration(hTestEvents);
  pRuntimeErrorEvent = list_getNext(hTestEvents);

  return runtimeErrorEvent;

end-proc;
