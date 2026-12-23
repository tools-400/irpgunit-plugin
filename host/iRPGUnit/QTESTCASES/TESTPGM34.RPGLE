**free
// ==========================================================================
//  iRPGUnit Fixture - Jenkins with ONFAILURE(*CONTINUE): log messages and
//  run time, skip() followed by an error in tearDown.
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

ctl-opt nomain option(*srcstmt);

//----------------------------------------------------------------------
//   Imported Procedures
//----------------------------------------------------------------------

/include qinclude,TESTCASE

dcl-pr qcmdexc extpgm('QCMDEXC');
  cmd    char(32702) options(*varsize) const;
  lenCmd packed(15: 5) const;
end-pr;

//----------------------------------------------------------------------
//   Global Variables
//----------------------------------------------------------------------

// Set by test_skipThenError: tearDown ends with an error.
dcl-s g_isErrorInTearDown ind inz(*off);

//----------------------------------------------------------------------
//   Error after skip(), see test_skipThenError.
//----------------------------------------------------------------------
dcl-proc tearDown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s zero int(10) inz(0);
  dcl-s result int(10);

  if (g_isErrorInTearDown);
    g_isErrorInTearDown = *off;
    result = 1 / zero;
  endif;

end-proc;

//----------------------------------------------------------------------
//   Success without assertions: three log messages and a run time of
//   at least one second.
//----------------------------------------------------------------------
dcl-proc test_logsWithDelay export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-c DLYJOB 'DLYJOB DLY(1)';

  logInfo('First message');
  logInfo('Second message');
  qcmdexc(DLYJOB: %len(DLYJOB));
  logInfo('Third message');

end-proc;

//----------------------------------------------------------------------
//   Error: skip() and then an error in tearDown.
//----------------------------------------------------------------------
dcl-proc test_skipThenError export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  g_isErrorInTearDown = *on;
  skip('Skipped before an error in tearDown');

end-proc;
