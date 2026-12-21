**FREE
// ==========================================================================
//  iRPGUnit Fixture - skip() in test procedures, log messages of all levels.
// ==========================================================================
//  Copyright (c) 2026 iRPGUnit Project Team
//  All rights reserved. This program and the accompanying materials
//  are made available under the terms of the Common Public License v1.0
//  which accompanies this distribution, and is available at
//  http://www.eclipse.org/legal/cpl-v10.html
// ==========================================================================
//    >>PRE-COMPILER<<
//      >>CRTCMD<<  RUCRTRPG    TSTPGM(&LI/&OB) +
//                              SRCFILE(&SL/&SF) SRCMBR(&SM);
//      >>IMPORTANT<<
//        >>PARM<< COPTION(*SRCSTMT *EVENTF);
//        >>PARM<< DBGVIEW(*LIST);
//      >>END-IMPORTANT<<
//      >>EXECUTE<<
//    >>END-PRE-COMPILER<<
// ==========================================================================

ctl-opt NoMain Option(*SrcStmt);

//----------------------------------------------------------------------
//   Imported Procedures
//----------------------------------------------------------------------

/include qinclude,TESTCASE

//----------------------------------------------------------------------
//   Skipped test with log messages of all levels.
//----------------------------------------------------------------------
dcl-proc test_skip export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  logDebug('Debug message');
  logInfo('Checking the precondition');
  logWarning('Warning message');
  skip('This test has been skipped on purpose');
  logInfo('Not reached after skip()');

end-proc;

//----------------------------------------------------------------------
//   skip() without a message.
//----------------------------------------------------------------------
dcl-proc test_skipNoMessage export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  skip();

end-proc;

//----------------------------------------------------------------------
//   Failure before skip(): Failure (ONFAILURE(*CONTINUE): skip() runs).
//----------------------------------------------------------------------
dcl-proc test_failureBeforeSkip export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  logInfo('Before the failure');
  assert(*off: 'Failure before skip');
  skip('Skipped after a failure');

end-proc;

//----------------------------------------------------------------------
//   skip() inside monitor: neither on-error nor endmon is reached.
//----------------------------------------------------------------------
dcl-proc test_skipInMonitor export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  monitor;
    skip('Skipped inside monitor');
  on-error;
    logInfo('Not reached: on-error');
  endmon;
  logInfo('Not reached: after endmon');

end-proc;

//----------------------------------------------------------------------
//   Successful test with log messages.
//----------------------------------------------------------------------
dcl-proc test_successWithLogs export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  logDebug('x = 1');
  assert(*on: 'Success');
  logWarning('Test data incomplete, using defaults');

end-proc;
