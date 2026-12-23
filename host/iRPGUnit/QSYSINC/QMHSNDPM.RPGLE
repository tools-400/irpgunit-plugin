**free

// Send Program Message API


dcl-pr qmhsndpm extpgm('QMHSNDPM');
  msgID          char(7) const;
  qMsgF          char(20) const;
  msgData        char(256) options(*varsize) const;
  msgDataLen     int(10) const;
  msgType        char(10) const;
  callStkEnt     char(1024) options(*varsize) const;
  callStkCnt     int(10) const;
  msgKey         char(4);
  error          char(1024) options(*varsize);
  lenCallStkEnt  int(10) options(*nopass) const;
  callStkEntQual char(20) options(*nopass) const;
  msgWaitTime    int(10) options(*nopass) const;
end-pr;


//----------------------------------------------------------------------
//   Symbolic Constants
//----------------------------------------------------------------------

// Call stack entry:
// - current call stack entry
dcl-c CUR_CALL_STK_ENT '*';

// - control boundary
dcl-c CONTROL_BOUNDARY '*CTLBDY';
