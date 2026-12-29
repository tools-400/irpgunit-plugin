**free
// Fixture of LibraryDumpTest, not part of the library: one test case
// whose 700 log events take more than 64 KiB in the user space, and a
// second test case behind it.
ctl-opt nomain option(*srcstmt);

/include qinclude,TESTCASE

dcl-proc test_manyLogs export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  dcl-s i int(10);

  for i = 1 to 700;
    logInfo('Log message ' + %char(i) + ' of test_manyLogs, written in a loop');
  endfor;

end-proc;

dcl-proc test_nextTestCase export;
  dcl-pi *n extproc(*dclcase);
  end-pi;

  logInfo('Log message of the next test case');

end-proc;
