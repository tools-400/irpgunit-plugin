**free

// Prototype for QleGetExp API.

// Get export pointer.

// http://publib.boulder.ibm.com/iseries/v5r2/ic2924/info/apis/qlegetexp.htm


dcl-pr qlegetexp pointer(*proc) extproc('QleGetExp');
  actMark  int(10) options(*omit) const;
  expNo    int(10) options(*omit) const;
  expNmLen int(10) options(*omit) const;
  expNm    char(32767) options(*varsize: *omit) const;
  pExp     pointer(*proc) options(*omit);
  expType  int(10) options(*omit);
  error    char(32767) options(*varsize: *omit) noopt;
end-pr;

// Named callable procedure.
dcl-ds qlegetexp_proc_t qualified template;
  procNm  like(procNm_t);
  procPtr pointer(*proc);
end-ds;

