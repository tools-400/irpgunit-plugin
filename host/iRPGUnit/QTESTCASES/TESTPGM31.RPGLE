**free
// ==========================================================================
//  iRPGUnit Fixture - skip() in tearDown and tearDownSuite is an error.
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
//   skip() is not allowed here: error.
//----------------------------------------------------------------------
dcl-proc tearDown export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  skip('Not allowed in tearDown');

end-proc;

//----------------------------------------------------------------------
//   skip() is not allowed here: error.
//----------------------------------------------------------------------
dcl-proc tearDownSuite export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  skip('Not allowed in tearDownSuite');

end-proc;

//----------------------------------------------------------------------
//   Error, because of skip() in tearDown.
//----------------------------------------------------------------------
dcl-proc test_success export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assert(*on: 'Success');

end-proc;

//----------------------------------------------------------------------
//   Error, because of skip() in tearDown.
//----------------------------------------------------------------------
dcl-proc test_failure export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  assert(*off: 'Failure');

end-proc;

//----------------------------------------------------------------------
//   Runtime error plus the error of skip() in tearDown.
//----------------------------------------------------------------------
dcl-proc test_runtimeError export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s divisor int(10) inz(0);
  dcl-s result int(10);

  result = 1 / divisor;

end-proc;
