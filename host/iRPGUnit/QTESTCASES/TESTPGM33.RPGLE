**free
// ==========================================================================
//  iRPGUnit Fixture - skip() inside monitor in tearDown is an error.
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

//----------------------------------------------------------------------
//   The error of skip() cannot be monitored.
//----------------------------------------------------------------------
dcl-proc tearDown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  monitor;
    skip('Not allowed in tearDown');
  on-error;
    logInfo('Not reached: on-error');
  endmon;
  logInfo('Not reached: after endmon');

end-proc;

//----------------------------------------------------------------------
//   Error, because of skip() in tearDown.
//----------------------------------------------------------------------
dcl-proc test_one export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assert(*on: 'Success');

end-proc;
