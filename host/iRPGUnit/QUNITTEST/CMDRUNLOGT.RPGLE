**FREE
// ==========================================================================
//  iRPGUnit SelfTest - Test CMDRUNLOG.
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
//     >>PARM<<  MODULE(&LI/CMDRUNLOGT);
//     >>PARM<<  BNDSRVPGM(&LI/RUMEMMGR);
//     >>PARM<<  BNDDIR(&LI/IRPGUNIT);
//     >>PARM<<  COPTION(*EVENTF);
//     >>PARM<<  BOPTION(*DUPPROC);
//   >>END-IMPORTANT<<
//   >>EXECUTE<<
// >>END-PRE-COMPILER<<
// ==========================================================================

ctl-opt NoMain Option(*SrcStmt);

/undefine ENABLE_DEBUG_MESSAGES

//----------------------------------------------------------------------
//   Imported Procedures
//----------------------------------------------------------------------

/copy qinclude,ASSERT
/copy qinclude,CALLSTACK
/copy qinclude,CMDRUNLOG
/copy qinclude,CMDRUNSRV
/copy qinclude,LIBL
/copy qinclude,MEMMGR
/copy qinclude,TYPES_H
/copy qinclude,STRING
/copy qinclude,PGMMSG
/copy qsysinc,memcpy

// CMDRUNPRTY is imported to mock module CMDRUNPRT. That way, we can
// test what would have been printed in the spool file, without
// involving the spool file API.
/copy qinclude,CMDRUNPRT

//----------------------------------------------------------------------
//   Constants
//----------------------------------------------------------------------

// Left margin of the log. Must match CMDRUNLOG.LEFT_MARGIN.
dcl-c MARGIN '     ';
dcl-c NO_SPEC_NBR '';

//----------------------------------------------------------------------
//   Global Variables
//----------------------------------------------------------------------

// The mock log lines and state.
dcl-s g_logIdx          int(10);
dcl-s g_logLine         char(80) Dim(100);
dcl-s g_logWasOpened    ind;
dcl-s g_logWasClosed    ind;
// Lets the mock clsPrt() end with an escape message, like DLTOVR
// with CPF9841 in the default activation group.
dcl-s g_clsPrtFails     ind;
// The (dummy) service program containing the tests.
dcl-ds g_testSrvPgm likeds(Object_t);
// The (dummy) test case name.
dcl-s g_testNm          like(ProcNm_t);
// Path and type of the XML stream file that is created
dcl-ds g_xmlStmfInfo    likeds(xmlStmfInfo_t) inz;

dcl-s g_prtWidth int(10) inz(40);

//----------------------------------------------------------------------
//   Test Definitions
//----------------------------------------------------------------------

dcl-proc setUp export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  clear g_logIdx;
  clear g_logLine;
  clear g_logWasOpened;
  clear g_logWasClosed;
  clear g_clsPrtFails;
  clear g_testSrvPgm;
  clear g_testNm;
  clear g_xmlStmfInfo;

  g_testSrvPgm.nm = 'MY_SRVPGM';
  setLogContext(g_testSrvPgm: DETAIL_ALL: OUTPUT_ALLWAYS: g_xmlStmfInfo);

  reset g_prtWidth;

end-proc;

dcl-proc tearDown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds noLibl likeds(liblData_t) inz;

  logCompMsg(*blank: 0: 0);    // Close log in all cases.

  // The other tests expect the report without a library list.
  updateLogContext(noLibl);

end-proc;


dcl-proc testLogSuccessWith1Assertion export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-c oneAssertion const(1);
  dcl-s r int(10);

  // Setup.

  g_testNm = 'successful_test_with_one_assertion';

  // Execution.

  logSuccess(g_testNm: NO_SPEC_NBR: oneAssertion);

  // Controls.

  assert(g_logWasOpened : 'Log was not opened');
  aEqual(MARGIN + '*** Tests of MY_SRVPGM ***         ': g_logLine(1));

  r = findRow('successful_test');
  assert(r > 0: 'Row starting with ''successful_test'' not found');

  aEqual(MARGIN + 'successful_test_with_one_asser     ': g_logLine(r));
  aEqual(MARGIN + 'tion - Success                     ': g_logLine(r+1));
  aEqual(MARGIN + '  1 assertions                     ': g_logLine(r+2));
  aEqual(MARGIN + '-----------------------            ': g_logLine(r+3));
  iEqual(r+4: g_logIdx);

end-proc;


dcl-proc testLogSuccessWith2Assertions export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-c twoAssertions const(2);
  dcl-s r int(10);

  // Setup.

  g_testNm = 'successful_test_with_two_assertions';

  // Execution.

  logSuccess(g_testNm: NO_SPEC_NBR: twoAssertions);

  // Controls.

  aEqual(MARGIN + '*** Tests of MY_SRVPGM ***        ': g_logLine(1));

  r = findRow('successful_test');
  assert(r > 0: 'Row starting with ''successful_test'' not found');

  aEqual(MARGIN + 'successful_test_with_two_asser    ': g_logLine(r ));
  aEqual(MARGIN + 'tions - Success                   ': g_logLine(r+1));
  aEqual(MARGIN + '  2 assertions                    ': g_logLine(r+2));
  aEqual(MARGIN + '-----------------------           ': g_logLine(r+3));
  iEqual(r+4: g_logIdx);

end-proc;


dcl-proc testLog2Successes export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s testNm2 like(g_testNm);
  dcl-s r int(10);

  // Setup.

  g_testNm  = 'successful_test_1';
  testNm2 = 'successful_test_2';

  // Execution.

  logSuccess(g_testNm: NO_SPEC_NBR: 0);
  logSuccess(testNm2: NO_SPEC_NBR: 0);

  // Controls.

  aEqual(MARGIN + '*** Tests of MY_SRVPGM ***    ': g_logLine(1));

  r = findRow('successful_test');
  assert(r > 0: 'Row starting with ''successful_test'' not found');

  aEqual(MARGIN + 'successful_test_1 - Success   ': g_logLine(r ) );
  aEqual(MARGIN + '  0 assertions                ': g_logLine(r+1));
  aEqual(MARGIN + '-----------------------       ': g_logLine(r+2));
  aEqual(MARGIN + ''                               : g_logLine(r+3));
  aEqual(MARGIN + 'successful_test_2 - Success   ': g_logLine(r+4));
  aEqual(MARGIN + '  0 assertions                ': g_logLine(r+5));
  aEqual(MARGIN + '-----------------------       ': g_logLine(r+6));
  iEqual(r+7: g_logIdx);

end-proc;


dcl-proc testLogFailureWithoutSpecNb export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds testFailureEvent likeds(testFailureEvent_t) inz;
  dcl-s r int(10);

  dcl-s pCallstk pointer;
  dcl-ds callstkEnt likeds(callStkEnt_t);

  // Setup.

  g_testNm = 'failure_without_spec_nb';

  pCallstk = Callstack_alloc(1: 'pCallstk');

  clear callstkEnt;
  callstkEnt.qStmt.qPgm.nm = 'MY_SRVPGM';
  callstkEnt.qStmt.qMod.nm = 'MY_SRVPGM';
  callstkEnt.qStmt.procNm = g_testNm;
  callstkEnt.qStmt.specNb = *blank;

  Callstack_addEntry(pCallstk: callstkEnt);

  testFailureEvent.pCallstk = pCallstk;

  // Execution.

  logFailure(g_testNm: testFailureEvent);

  // Controls.

  assert(g_logWasOpened: 'Log was not opened' );
  aEqual(MARGIN + '*** Tests of MY_SRVPGM ***        ': g_logLine(1));

  r = findRow('failure_without');
  assert(r > 0: 'Row starting with ''failure_without'' not found');

  aEqual(MARGIN + 'failure_without_spec_nb - FAIL    ': g_logLine(r ));
  aEqual(MARGIN + 'URE                               ': g_logLine(r+1));
  aEqual(MARGIN + '                                  ': g_logLine(r+2)); // new with *JENKINS2
  aEqual(MARGIN + '  failure_without_spec_nb (MY_    ': g_logLine(r+3));
  aEqual(MARGIN + 'SRVPGM->MY_SRVPGM:*N)             ': g_logLine(r+4));
  aEqual(MARGIN + '                                  ': g_logLine(r+5)); // new with *JENKINS2
  aEqual(MARGIN + 'Expected:          Not availab    ': g_logLine(r+6));
  aEqual(MARGIN + 'le                                ': g_logLine(r+7));
  aEqual(MARGIN + 'Actual:            Not availab    ': g_logLine(r+8));
  aEqual(MARGIN + 'le                                ': g_logLine(r+9));
  aEqual(MARGIN + '-----------------------           ': g_logLine(r+10));
  aEqual(MARGIN + '                                  ': g_logLine(r+11));
  iEqual(r+11: g_logIdx);

on-exit;
  MemMgr_dealloc(pCallstk: 'pCallstk');

end-proc;


dcl-proc testLogErrorWithoutMsgId export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds excpMsgInfo likeds(Msg_t);
  dcl-s r int(10);

  // Setup.

  g_testNm = 'error_with_missing_msg_id';
  excpMsgInfo.Id = *blank;
  excpMsgInfo.txt = 'Error message.';
  excpMsgInfo.qSndStmt.qPgm.nm = 'ERRORPGM';
  excpMsgInfo.qSndStmt.procNm = 'error_proc';
  excpMsgInfo.qSndStmt.specNb = '1000';

  // Execution.

  logError(g_testNm: excpMsgInfo);

  // Controls.

  assert(g_logWasOpened : 'Log was not opened');
  aEqual(MARGIN + '*** Tests of MY_SRVPGM ***        ': g_logLine(1));

  r = findRow('error_with');
  assert(r > 0: 'Row starting with ''error_with'' not found');

  aEqual(MARGIN + 'error_with_missing_msg_id - ERROR ': g_logLine(r));
  aEqual(MARGIN + 'Error message.                    ': g_logLine(r+1));
  aEqual(MARGIN + '  error_proc (ERRORPGM->:1000)    ': g_logLine(r+2));
  aEqual(MARGIN + '-----------------------           ': g_logLine(r+3));
  iEqual(r+4: g_logIdx);

end-proc;


dcl-proc testLogErrorWithoutExcpInfoOrigin export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds excpMsgInfo likeds(Msg_t);
  dcl-s r int(10);

  // Setup.

  g_testNm = 'error_without_origin_info';
  excpMsgInfo.Id = 'CPF1234';
  excpMsgInfo.txt = 'Error message.';
  excpMsgInfo.qSndStmt.qPgm.nm = *blank;
  excpMsgInfo.qSndStmt.procNm = *blank;
  excpMsgInfo.qSndStmt.specNb = *blank;

  // Execution.

  logError(g_testNm: excpMsgInfo);

  // Controls.

  aEqual(MARGIN + '*** Tests of MY_SRVPGM ***        ': g_logLine(1));

  r = findRow('error_without');
  assert(r > 0: 'Row starting with ''error_without'' not found');

  aEqual(MARGIN + 'error_without_origin_info - ERROR ': g_logLine(r));
  aEqual(MARGIN + 'CPF1234 - Error message.          ': g_logLine(r+1));
  aEqual(MARGIN + '-----------------------           ': g_logLine(r+2));
  iEqual(r+3: g_logIdx);

end-proc;


dcl-proc testLogCompMsg export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s r int(10);

  // Execution.

  logCompMsg('Completion message': 0: 0);

  // Controls.

  assert(g_logWasOpened: 'Log was not opened');
  aEqual(MARGIN + '*** Tests of MY_SRVPGM ***        ': g_logLine(1));

  r = findRow('Library list:');
  assert(r > 0: 'Row starting with ''Library list:'' not found');

  aEqual(MARGIN + 'Completion message                ': g_logLine(r+2));
  assert(r+2 = g_logIdx
  : 'Line with ''Completion message'' must be the last one');
  assert(g_logWasClosed: 'Log was not closed');

end-proc;


//----------------------------------------------------------------------
// A runtime error ends the report, therefore the log must be closed.
// See: https://github.com/tools-400/irpgunit-plugin/issues/23
//----------------------------------------------------------------------
dcl-proc testLogRuntimeErrorClosesLog export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s r int(10);

  // Execution.

  logRuntimeError('Runtime error: Load failed.');

  // Controls.

  assert(g_logWasOpened: 'Log was not opened');
  aEqual(MARGIN + '*** Tests of MY_SRVPGM ***': g_logLine(1));

  r = findRow('Runtime error:');
  assert(r > 0: 'Row starting with ''Runtime error:'' not found');
  assert(r = g_logIdx: 'Line with ''Runtime error:'' must be the last one');
  assert(g_logWasClosed: 'Log was not closed after the runtime error');

end-proc;


//----------------------------------------------------------------------
// The report of the next test suite must not be appended to the log
// of a runtime error, also when the activation group of the runner
// is not deleted between the two runs.
// See: https://github.com/tools-400/irpgunit-plugin/issues/23
//----------------------------------------------------------------------
dcl-proc testLogAfterRuntimeErrorOpensNewLog export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  // Setup: runtime error of a test suite that cannot be loaded.

  logRuntimeError('Runtime error: Load failed.');

  clear g_logIdx;
  clear g_logLine;
  clear g_logWasOpened;
  clear g_logWasClosed;

  g_testSrvPgm.nm = 'NXT_SRVPGM';
  setLogContext(g_testSrvPgm: DETAIL_ALL: OUTPUT_ALLWAYS: g_xmlStmfInfo);

  // Execution: run of the next test suite.

  logCompMsg('Completion message': 0: 0);

  // Controls.

  assert(g_logWasOpened: 'Log of the next test suite was not opened');
  aEqual(MARGIN + '*** Tests of NXT_SRVPGM ***': g_logLine(1));
  assert(g_logWasClosed: 'Log of the next test suite was not closed');

end-proc;


//----------------------------------------------------------------------
// In the default activation group clsPrt() ends with an escape message,
// because DLTOVR does not find the override of opnPrt() (CPF9841).
// The report of the next test suite must be opened anyway.
// See: https://github.com/tools-400/irpgunit-plugin/issues/23
//----------------------------------------------------------------------
dcl-proc testLogAfterFailedCloseOpensNewLog export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s isEscaped ind inz(*off);

  // Setup: runtime error, whose log ends with an escape message of
  // clsPrt(), monitored like in CMDRUNSRV.raiseRUError().

  g_clsPrtFails = *on;
  monitor;
    logRuntimeError('Runtime error: Load failed.');
  on-error;
    isEscaped = *on;
  endmon;
  g_clsPrtFails = *off;

  assert(isEscaped: 'Mock clsPrt() did not end with an escape message');

  clear g_logIdx;
  clear g_logLine;
  clear g_logWasOpened;
  clear g_logWasClosed;

  g_testSrvPgm.nm = 'NXT_SRVPGM';
  setLogContext(g_testSrvPgm: DETAIL_ALL: OUTPUT_ALLWAYS: g_xmlStmfInfo);

  // Execution: run of the next test suite.

  logCompMsg('Completion message': 0: 0);

  // Controls.

  assert(g_logWasOpened: 'Log of the next test suite was not opened');
  aEqual(MARGIN + '*** Tests of NXT_SRVPGM ***': g_logLine(1));

end-proc;


//----------------------------------------------------------------------
// A run, that ends while it writes its report, leaves the report open
// in a named activation group. The next run must close it at its start,
// so that its own report gets its own spooled file and header.
//----------------------------------------------------------------------
dcl-proc testResetLogContextClosesOpenLog export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  // Setup: report of a run, that ended before its completion message.

  logSuccess('test_of_previous_run': NO_SPEC_NBR: 1);

  assert(g_logWasOpened: 'Log of the previous run was not opened');
  assert(not g_logWasClosed: 'Log of the previous run must still be open');

  // Execution: start of the next run.

  resetLogContext();

  // Controls.

  assert(g_logWasClosed: 'Log of the previous run was not closed');

  clear g_logIdx;
  clear g_logLine;
  clear g_logWasOpened;

  g_testSrvPgm.nm = 'NXT_SRVPGM';
  setLogContext(g_testSrvPgm: DETAIL_ALL: OUTPUT_ALLWAYS: g_xmlStmfInfo);
  logCompMsg('Completion message': 0: 0);

  assert(g_logWasOpened: 'Log of the next test suite was not opened');
  aEqual(MARGIN + '*** Tests of NXT_SRVPGM ***': g_logLine(1));

end-proc;


//----------------------------------------------------------------------
// Without an open report resetLogContext() must not close a report,
// because clsPrt() can only close an open spooled file.
//----------------------------------------------------------------------
dcl-proc testResetLogContextWithoutOpenLog export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  // Execution.

  resetLogContext();

  // Controls.

  assert(not g_logWasClosed: 'clsPrt() must not be called without an open log');

end-proc;


//----------------------------------------------------------------------
// The report of a run, whose library list cannot be set, must not show
// the library list of the previous run.
//----------------------------------------------------------------------
dcl-proc testResetLogContextClearsLibraryList export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds liblData likeds(liblData_t) inz;
  dcl-s r int(10);

  // Setup: library list of the previous run.

  liblData.curlib = 'PRVCURLIB';
  liblData.libl.nume = 1;
  liblData.libl.lib(1) = 'PRVLIB';
  updateLogContext(liblData);

  // Execution: start of the next run.

  resetLogContext();

  // Controls.

  logCompMsg('Completion message': 0: 0);

  r = findRow('Cur. library:');
  assert(r > 0: 'Row starting with ''Cur. library:'' not found');
  aEqual(MARGIN + 'Cur. library:': g_logLine(r));
  aEqual(MARGIN + 'Library list: *NONE': g_logLine(r+1));

end-proc;


//----------------------------------------------------------------------
// RUPGMRMT writes the spooled file of the report into the user space.
// A run without report must not return the spooled file of the
// previous run, also when the activation group survives the run.
//----------------------------------------------------------------------
dcl-proc testResetLogContextForgetsSplf export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds splf likeds(splf_t);

  // Setup: report of the previous run.

  logCompMsg('Completion message': 0: 0);

  splf = getLogSplF();
  aEqual('QSYSPRT': splf.nm);
  iEqual(1: splf.nbr);

  // Execution: start of the next run, that writes no report.

  resetLogContext();

  // Controls.

  splf = getLogSplF();
  aEqual('': splf.nm);
  iEqual(0: splf.nbr);

end-proc;


//----------------------------------------------------------------------
// The below layout must be ensured over the time, because the spooled
// file is parsed by the VS Code 'IBM i Testing' extension.
// See:
//    https://github.com/tools-400/irpgunit/issues/22
//    https://github.com/IBM/vscode-ibmi-testing
//----------------------------------------------------------------------
// ....+....1....+....2....+....3....+....4....+....5....+....8....+....7....+....8
//      XML file    : '/home/RADDATZ/this_is_an-extra_ordinary_very_long_path'
//                    '_name_that_requires_more_than_two_lines_for_beeing_pri'
//                    'nted_on_the_iRPGUnit_spooled_file/irpgunit-ruplugint1.'
//                    'xml'
//      XML type    : *JENKINS1
//----------------------------------------------------------------------
dcl-proc testLogStmfPath export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  clear g_logIdx;
  clear g_logLine;
  clear g_logWasOpened;
  clear g_logWasClosed;
  clear g_testSrvPgm;
  clear g_testNm;
  clear g_xmlStmfInfo;

  g_xmlStmfInfo.path = '/home/RADDATZ/this_is_an-extra_ordinary_very_long_path_name_+
                      that_requires_more_than_two_lines_for_beeing_printed_on_the_+
                      iRPGUnit_spooled_file/irpgunit-ruplugint1.xml';
  g_xmlStmfInfo.type = '*JENKINS2';

  g_prtWidth = 80;

  g_testSrvPgm.nm = 'MY_SRVPGM';
  setLogContext(g_testSrvPgm: DETAIL_ALL: OUTPUT_ALLWAYS: g_xmlStmfInfo);

  // Execution.

  logStmfPath('XML file    : ': g_xmlStmfInfo.path);
  logRawLine('XML type    : ' + g_xmlStmfInfo.type);

  // Controls.

  aEqual(MARGIN + 'XML file    : ''/home/RADDATZ/this_is_an-extra_ordinary_very_long_path'''
        : g_logLine(1));
  aEqual(MARGIN + '              ''_name_that_requires_more_than_two_lines_for_beeing_pri'''
        : g_logLine(2));
  aEqual(MARGIN + '              ''nted_on_the_iRPGUnit_spooled_file/irpgunit-ruplugint1.'''
        : g_logLine(3));
  aEqual(MARGIN + '              ''xml'''
        : g_logLine(4));
  aEqual(MARGIN + 'XML type    : *JENKINS2'
        : g_logLine(5));
  iEqual(5: g_logIdx);

end-proc;


dcl-proc testLogRawLine export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  // Execution.

  logRawLine('A short text');

  // Controls.

  aEqual(MARGIN + 'A short text                      ': g_logLine(1));
  iEqual(1: g_logIdx);

end-proc;


dcl-proc testLogRawLineWithWrapping export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s longText char(256);


  // Setup.

  //          111111111122222222223333333333444444444455
  // 123456789012345678901234567890123456789012345678901
  longText = 'A very very very very very very very very long text';

  // Execution.

  logRawLine( longText );

  // Controls.

  //          1111111111222222222233333333334
  // 1234567890123456789012345678901234567890
  aEqual(MARGIN + 'A very very very very very ver': g_logLine(1));
  aEqual(MARGIN + 'y very very long text': g_logLine(2));
  iEqual(2: g_logIdx);

end-proc;


//----------------------------------------------------------------------
// A skipped test case is logged like a failure: name, message and call
// stack.
//----------------------------------------------------------------------
dcl-proc testLogSkipped export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds skipEvent likeds(testSkipEvent_t) inz(*likeds);
  dcl-s r int(10);

  // Setup.

  skipEvent.msg = 'Skipped on purpose';
  skipEvent.pCallstk = newCallstack('4000');

  // Execution.

  logSkipped('test_skip': skipEvent: 0: 0);

  // Controls.

  assert(g_logWasOpened: 'Log was not opened');

  r = findRow('test_skip - SKIPPED');
  assert(r > 0: 'Row starting with ''test_skip - SKIPPED'' not found');
  aEqual(MARGIN + 'Skipped on purpose': %trimr(g_logLine(r+1)));
  aEqual(MARGIN + '  test_skip (PGM->MOD:4000)': %trimr(g_logLine(r+2)));
  aEqual(MARGIN + '-----------------------': %trimr(g_logLine(r+3)));

on-exit;
  MemMgr_dealloc(skipEvent.pCallstk: 'pCallstk');

end-proc;


//----------------------------------------------------------------------
// The log messages of the test case are logged in the block of the
// test case, after the call stack.
//----------------------------------------------------------------------
dcl-proc testLogSkippedWithLogMessages export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds skipEvent likeds(testSkipEvent_t) inz(*likeds);
  dcl-ds logEvent likeds(testLogEvent_t) inz(*likeds);
  dcl-ds testCaseResult likeds(testCaseResult_t) inz;
  dcl-s r int(10);

  // Setup.

  testCaseResult = initTestResult(TEST_CASE_SKIPPED: 'test_skip');

  logEvent.level = LOG_EVENT_DEBUG;
  logEvent.assertProc = 'logDebug';
  logEvent.msg = 'Debug message';
  logEvent.pCallstk = newCallstack('3700');
  addLogTestEvent(testCaseResult.hTestEvents: logEvent);

  logEvent.level = LOG_EVENT_INFO;
  logEvent.assertProc = 'logInfo';
  logEvent.msg = 'Log message';
  logEvent.pCallstk = newCallstack('3800');
  addLogTestEvent(testCaseResult.hTestEvents: logEvent);

  skipEvent.msg = 'Skipped on purpose';
  skipEvent.pCallstk = newCallstack('4000');

  // Execution: debug messages are below log level *INFO.

  setTestCaseLogEvents(testCaseResult.hTestEvents: LOG_LEVEL_INFO);
  logSkipped('test_skip': skipEvent: 0: 0);

  // Controls.

  r = findRow('test_skip - SKIPPED');
  assert(r > 0: 'Row starting with ''test_skip - SKIPPED'' not found');
  aEqual(MARGIN + '  test_skip (PGM->MOD:4000)': %trimr(g_logLine(r+2)));
  aEqual(MARGIN + '[INFO] Log message (line 3800)': %trimr(g_logLine(r+3)));
  aEqual(MARGIN + '-----------------------': %trimr(g_logLine(r+4)));

on-exit;
  MemMgr_dealloc(skipEvent.pCallstk: 'pCallstk');
  disposeTestResult(testCaseResult);

end-proc;


//----------------------------------------------------------------------
// With OUTPUT(*ERROR) a skipped test case is logged only, if there are
// failures or errors.
//----------------------------------------------------------------------
dcl-proc testLogSkippedOutputError export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-ds skipEvent likeds(testSkipEvent_t) inz(*likeds);

  // Setup.

  setLogContext(g_testSrvPgm: DETAIL_BASIC: OUTPUT_ERROR: g_xmlStmfInfo);
  skipEvent.msg = 'Skipped on purpose';

  // Execution and controls.

  logSkipped('test_skip': skipEvent: 0: 0);
  assert(not g_logWasOpened: 'Log must not be opened without failures and errors');

  logSkipped('test_skip': skipEvent: 1: 0);
  assert(g_logWasOpened: 'Log was not opened');
  assert(findRow('test_skip - SKIPPED') > 0: 'Row ''test_skip - SKIPPED'' not found');

end-proc;


//----------------------------------------------------------------------
// Callstack_get() returns an empty entry for an index below 1, like
// for an index above the number of entries.
//----------------------------------------------------------------------
dcl-proc testCallstackGetIndexBelow1 export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s pCallstk pointer;
  dcl-ds callstkEnt likeds(callStkEnt_t);

  // Setup.

  pCallstk = Callstack_alloc(1: 'pCallstk');

  clear callstkEnt;
  callstkEnt.qStmt.qPgm.nm = 'MY_SRVPGM';
  callstkEnt.qStmt.procNm = 'myProc';
  Callstack_addEntry(pCallstk: callstkEnt);

  // Execution.

  callstkEnt = Callstack_get(pCallstk: 0);

  // Controls.

  assert(callstkEnt.qStmt.qPgm.nm = '': 'Entry 0 is not empty.');
  assert(callstkEnt.qStmt.procNm = '': 'Entry 0 is not empty.');

on-exit;
  Callstack_dealloc(pCallstk: 'pCallstk');

end-proc;


//----------------------------------------------------------------------
//   Support Procedures
//----------------------------------------------------------------------

// Procedure to mock module CMDRUNPRT.
dcl-proc clsPrt export;
  dcl-pi *n;
  end-pi;

  g_logWasClosed = *on;

  if (g_clsPrtFails);
    sndEscapeMsgToCaller('Override not found at specified level.');
  endif;

end-proc;


// Procedure to mock module CMDRUNPRT.
dcl-proc getPrtWidth export;
  dcl-pi *n int(10);
  end-pi;

  return g_prtWidth;

end-proc;


// Procedure to mock module CMDRUNPRT.
dcl-proc opnPrt export;
  dcl-pi *n;
    testPgmNm   const like(Object_t.nm);
  end-pi;

  g_logWasOpened = *on;
  aEqual(g_testSrvPgm.nm: testPgmNm);

end-proc;


// Procedure to mock module CMDRUNPRT.
dcl-proc getSplf export;
  dcl-pi *n likeds(splF_t);
  end-pi;

  dcl-ds splF likeds(splF_t);

  splF.system = 'SYSTEM';
  splF.nm = 'QSYSPRT';
  splF.nbr = 1;
  splF.job = 'RPGUNIT';

  return splF;

end-proc;


// Procedure to mock module CMDRUNPRT.
dcl-proc prtLine export;
  dcl-pi *n;
    line   char(80) const;
  end-pi;

  g_logIdx += 1;
  g_logLine(g_logIdx) = line;

  sndPlainDbgMsg(%char(g_logIdx) + ': ' + g_logLine(g_logIdx));

end-proc;


//----------------------------------------------------------------------
// Returns a new call stack with one entry of program PGM and module MOD.
//----------------------------------------------------------------------
dcl-proc newCallstack;
  dcl-pi *n pointer extproc(*dclcase);
    specNb char(10) const;
  end-pi;

  dcl-s pCallstk pointer;
  dcl-ds callstkEnt likeds(callStkEnt_t) inz;

  pCallstk = Callstack_alloc(1: 'pCallstk');

  callstkEnt.qStmt.qPgm.nm = 'PGM';
  callstkEnt.qStmt.qMod.nm = 'MOD';
  callstkEnt.qStmt.procNm = 'test_skip';
  callstkEnt.qStmt.specNb = specNb;
  Callstack_addEntry(pCallstk: callstkEnt);

  return pCallstk;

end-proc;


// Helper to search a row starting with a given string.
dcl-proc findRow;
  dcl-pi *n int(10) extproc(*dclcase);
    value   varchar(80) const;
  end-pi;

  dcl-s i int(10);

  for i = 1 to g_logIdx;
    if (startsWith(value: %trim(g_logLine(i))));
      return i;
    endif;
  endfor;

  return -1;

end-proc;

//----------------------------------------------------------------------
// Sends a debug message to the job log.
//----------------------------------------------------------------------
dcl-proc sndPlainDbgMsg;
  dcl-pi *n extproc(*dclcase);
    i_msg varchar(256) const;
  end-pi;

/if defined(ENABLE_DEBUG_MESSAGES)
  snd-msg *INFO '[DEBUG] ' + i_msg %target(*caller);
/endif

end-proc;

