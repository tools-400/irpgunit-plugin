**free
// ==========================================================================
//  iRPGUnit - Plug-in Test Runner.
// ==========================================================================
//  Copyright (c) 2013-2019 iRPGUnit Project Team
//  All rights reserved. This program and the accompanying materials
//  are made available under the terms of the Common Public License v1.0
//  which accompanies this distribution, and is available at
//  http://www.eclipse.org/legal/cpl-v10.html
// ==========================================================================
// >>PRE-COMPILER<<
//   >>CRTCMD<<  CRTRPGMOD MODULE(&LI/&OB) SRCFILE(&SL/&SF) SRCMBR(&SM);
//   >>IMPORTANT<<
//     >>PARM<<  TRUNCNBR(*NO);
//     >>PARM<<  DBGVIEW(*LIST);
//     >>PARM<<  OPTION(*EVENTF);
//   >>END-IMPORTANT<<
//   >>EXECUTE<<
//   >>CMD<<     CRTPGM  PGM(&LI/&OB) +
//                       BNDSRVPGM(&LI/RUTESTCASE &LI/RUMEMMGR) +
//                       ACTGRP(*NEW) BNDDIR(&LI/IRPGUNIT) DETAIL(*BASIC);
// >>END-PRE-COMPILER<<
// ==========================================================================

/include qinclude,H_SPEC
/include qinclude,COPYRIGHT

//----------------------------------------------------------------------
//   Exported Procedures
//----------------------------------------------------------------------

dcl-pr A_TESTRMT extpgm('A_TESTRMT') end-pr;

//----------------------------------------------------------------------
//   Imported Procedures
//----------------------------------------------------------------------

/include qinclude,TYPES_H
/include qinclude,CALLSTACK
/include qinclude,CMDRUNSRV
/include qinclude,CMDRUNV
/include qinclude,PGMMSG
/include qinclude,RMTRUNSRV
/include qinclude,USRSPC

//----------------------------------------------------------------------
//   Main Procedure
//----------------------------------------------------------------------
dcl-pi A_TESTRMT end-pi;

dcl-s g_isSuccess ind inz;
dcl-ds gi_userspace likeds(object_t) inz;
dcl-ds gi_testSuite likeds(object_t) inz;
dcl-ds gi_procNames likeds(ProcNms_t) inz;
dcl-s gi_order like(order_t) inz;
dcl-s gi_detail like(detail_t) inz;
dcl-s gi_onFailure like(onFailure_t) inz;
dcl-s gi_output like(output_t) inz;
dcl-ds gi_libl likeds(libL_t) inz;
dcl-ds gi_qJobD likeds(Object_t) inz;
dcl-s gi_rclrsc like(rclrsc_t) inz;
dcl-s gi_xmlStmf like(stmf_fl_t) inz;
dcl-s gi_xmlType like(xmlType_t) inz;
dcl-s gio_msg varchar(256) inz;

dcl-ds g_qUsrSpc likeds(Object_t) inz;

g_qUsrSpc.nm = 'A_TESTRMT';
g_qUsrSpc.lib = 'QTEMP';
crtUsrSpc(g_qUsrSpc: 'iRPGUnit - User Space of A_TESTRMT');

gi_userspace.lib = 'QTEMP';
gi_userspace.nm = 'A_TESTRMT';
gi_testSuite.lib = 'RPGUNITDVP';
gi_testSuite.nm = 'RUPLUGINT3';
gi_procNames.numE = 2;
gi_procNames.name(1) = 'testToggleOK_1';
gi_procNames.name(2) = 'testToggleOK_2';
gi_order = ORDER_API;
gi_detail = DETAIL_BASIC;
gi_output = OUTPUT_ERROR;
gi_libl.numE = 1;
gi_libl.lib(1) = LIBRARY_LIST_CURRENT;
gi_qJobD.lib = '';
gi_qJobD.nm = JOBD_DEFAULT;
gi_rclrsc = RCLRSC_NO;
gi_xmlStmf = '';
gi_xmlType = '*JENKINS2';

g_isSuccess =
  runTestSuite(
    gi_userspace: gi_testSuite: gi_procNames: gi_order:
    gi_detail: gi_onFailure: gi_output: gi_libl: gi_qJobD: gi_rclrsc:
    gi_xmlStmf: gi_xmlType: gio_msg);

*inlr = *on;
