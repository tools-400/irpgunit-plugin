/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.junit.userspace;

import java.nio.ByteBuffer;
import java.util.ArrayList;
import java.util.List;

import com.ibm.as400.access.CharConverter;

/**
 * Lists the fields of a result user space of version 7 as
 * <code>name=value</code> lines, in the order of the chains, following the
 * layout of SPEC.md of issue 25 (section 5) and the templates of
 * <code>RMTRUNSRV.RPGLE</code> - independent of the parser of the plug-in.
 * <p>
 * Offsets are left out, because they depend on the order in which the writer
 * puts the variable parts, and so are the total length and the execution time
 * of a test case. Two user spaces with the same content give the same lines,
 * also when they were written in different CCSIDs.
 */
final class UserSpaceFields {

    private final byte[] bytes;
    private final CharConverter converter;
    private final List<String> lines = new ArrayList<>();

    private UserSpaceFields(byte[] aBytes, int aCcsid) throws Exception {
        bytes = aBytes;
        converter = new CharConverter(aCcsid);
    }

    /**
     * Returns the fields of a user space of version 7.
     *
     * @param aBytes used part of the user space
     * @param aCcsid CCSID of its text fields
     * @return one line per field
     * @throws Exception if the CCSID is not supported
     */
    static List<String> of(byte[] aBytes, int aCcsid) throws Exception {
        UserSpaceFields fields = new UserSpaceFields(aBytes, aCcsid);
        fields.readUserSpace();
        return fields.lines;
    }

    private void readUserSpace() {

        add("version", integer(4));
        add("testSuite", text(8, 20));
        add("numRuns", integer(28));
        add("numAsserts", integer(32));
        add("numFailures", integer(36));
        add("numErrors", integer(40));
        add("numTestCases", integer(48));
        add("system", text(52, 10));
        add("splfName", text(62, 10));
        add("splfNbr", integer(72));
        add("job", text(76, 26));
        add("qSrcMbr", text(102, 30));
        add("numTestCasesRtn", integer(132));
        add("typeOfSrc", text(136, 10));
        add("lenSrcStmf", integer(150));
        if (integer(150) > 0) {
            add("srcStmf", text(integer(146), integer(150)));
        }
        add("numSkipped", integer(154));
        add("reserved_1", text(158, 98));

        int testCase = integer(44);
        for (int i = 0; i < integer(132); i++) {
            testCase = readTestCase(i, testCase);
        }
    }

    private int readTestCase(int anIndex, int anEntry) {

        String prefix = "testCase[" + anIndex + "].";
        add(prefix + "reserved_2", integer(anEntry + 4));
        add(prefix + "reserved_0", shortInt(anEntry + 8));
        add(prefix + "outcome", text(anEntry + 10, 1));
        add(prefix + "reserved_1", text(anEntry + 11, 1));
        add(prefix + "numAsserts", integer(anEntry + 12));
        add(prefix + "text", text(integer(anEntry + 24), shortInt(anEntry + 28)));

        int numEvents = integer(anEntry + 30);
        add(prefix + "numTestCaseEvents", numEvents);
        int event = integer(anEntry + 34);
        for (int i = 0; i < numEvents; i++) {
            event = readEvent(prefix + "event[" + i + "].", event);
        }

        return integer(anEntry);
    }

    private int readEvent(String aPrefix, int anEntry) {

        add(aPrefix + "outcome", text(anEntry, 1));
        add(aPrefix + "logLevel", hex(anEntry + 1, 1));
        add(aPrefix + "reserved_0", shortInt(anEntry + 2));
        add(aPrefix + "assertProcNm", optionalText(integer(anEntry + 8), shortInt(anEntry + 12)));
        add(aPrefix + "excpMsg", optionalText(integer(anEntry + 14), shortInt(anEntry + 18)));
        add(aPrefix + "lenSndInf", shortInt(anEntry + 24));
        add(aPrefix + "lenRcvInf", shortInt(anEntry + 30));
        if (integer(anEntry + 20) > 0) {
            readMessageInfo(aPrefix + "sender.", integer(anEntry + 20));
        }
        if (integer(anEntry + 26) > 0) {
            readMessageInfo(aPrefix + "receiver.", integer(anEntry + 26));
        }

        int numCallStackEntries = shortInt(anEntry + 36);
        add(aPrefix + "numCallStkE", numCallStackEntries);
        int callStackEntry = integer(anEntry + 32);
        for (int i = 0; i < numCallStackEntries; i++) {
            callStackEntry = readCallStackEntry(aPrefix + "callStack[" + i + "].", callStackEntry);
        }

        if (integer(anEntry + 38) > 0) {
            readLogValue(aPrefix + "expected.", integer(anEntry + 38));
        }
        if (integer(anEntry + 42) > 0) {
            readLogValue(aPrefix + "actual.", integer(anEntry + 42));
        }

        return integer(anEntry + 4);
    }

    private void readMessageInfo(String aPrefix, int anEntry) {
        add(aPrefix + "lenEntry", shortInt(anEntry));
        add(aPrefix + "program", text(anEntry + 2, 20));
        add(aPrefix + "module", text(anEntry + 22, 20));
        add(aPrefix + "specNb", text(anEntry + 42, 10));
        add(aPrefix + "procNm", text(integer(anEntry + 52), shortInt(anEntry + 56)));
    }

    private int readCallStackEntry(String aPrefix, int anEntry) {
        add(aPrefix + "lenEntry", shortInt(anEntry + 4));
        add(aPrefix + "program", text(anEntry + 6, 20));
        add(aPrefix + "module", text(anEntry + 26, 20));
        add(aPrefix + "specNb", text(anEntry + 46, 10));
        add(aPrefix + "procNm", text(integer(anEntry + 56), shortInt(anEntry + 60)));
        add(aPrefix + "qSrcMbr", text(anEntry + 62, 30));
        add(aPrefix + "typeOfSrc", text(anEntry + 92, 10));
        add(aPrefix + "lenSrcStmf", integer(anEntry + 106));
        if (integer(anEntry + 106) > 0) {
            add(aPrefix + "srcStmf", text(integer(anEntry + 102), integer(anEntry + 106)));
        }
        add(aPrefix + "reserved", hex(anEntry + 110, 12));
        return integer(anEntry);
    }

    private void readLogValue(String aPrefix, int anEntry) {
        add(aPrefix + "lenEntry", shortInt(anEntry));
        add(aPrefix + "originalLength", shortInt(anEntry + 4));
        add(aPrefix + "dataType", text(integer(anEntry + 6), shortInt(anEntry + 10)));
        add(aPrefix + "isTruncated", hex(anEntry + 12, 1));
        add(aPrefix + "value", optionalText(integer(anEntry + 13), shortInt(anEntry + 2)));
    }

    private void add(String aName, Object aValue) {
        lines.add(aName + "=" + aValue);
    }

    private int integer(int anOffset) {
        return ByteBuffer.wrap(bytes, anOffset, 4).getInt();
    }

    private int shortInt(int anOffset) {
        return ByteBuffer.wrap(bytes, anOffset, 2).getShort();
    }

    private String text(int anOffset, int aLength) {
        return converter.byteArrayToString(bytes, anOffset, aLength);
    }

    private String optionalText(int anOffset, int aLength) {
        if (anOffset <= 0 || aLength <= 0) {
            return "";
        }
        return text(anOffset, aLength);
    }

    private String hex(int anOffset, int aLength) {
        StringBuilder hex = new StringBuilder();
        for (int i = 0; i < aLength; i++) {
            hex.append(String.format("%02X", bytes[anOffset + i] & 0xFF));
        }
        return hex.toString();
    }
}
