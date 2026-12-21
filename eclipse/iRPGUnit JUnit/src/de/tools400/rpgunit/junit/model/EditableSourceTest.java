/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.junit.model;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.StringReader;

import org.junit.Test;

import de.tools400.rpgunit.core.model.local.EditableSourceMember;
import de.tools400.rpgunit.core.model.local.EditableSourceStreamFile;

/**
 * Checks, how the editor is positioned to the statement of an event (issue #4):
 * the sequence number of a source member, the line of a source stream file and
 * the sources, whose statement numbers are no lines.
 */
public class EditableSourceTest {

    @Test
    public void testFindSequentialLineNumber() throws IOException {

        String tLines = "000100000000**FREE\n" //
            + "000200000000ctl-opt nomain;\n" //
            + "000201251221// inserted line\n" //
            + "000300000000dcl-proc test_one export;\n";

        assertEquals(1, findLine(tLines, 100));
        assertEquals(3, findLine(tLines, 201));
        assertEquals(4, findLine(tLines, 300));
        assertEquals(-1, findLine(tLines, 400));
    }

    @Test
    public void testFindSequentialLineNumberSkipsLinesWithoutSequenceNumber() throws IOException {

        String tLines = "\n" //
            + "short\n" //
            + "      dcl-s x int(10);\n" //
            + "000100000000x = 1;\n";

        assertEquals(4, findLine(tLines, 100));
        assertEquals(-1, findLine(tLines, 0));
    }

    @Test
    public void testIsCobolSourceType() {

        assertTrue(EditableSourceMember.isCobolSourceType("CBLLE"));
        assertTrue(EditableSourceMember.isCobolSourceType("sqlcblle"));
        assertTrue(EditableSourceMember.isCobolSourceType(" CBLLE "));
        assertFalse(EditableSourceMember.isCobolSourceType("RPGLE"));
        assertFalse(EditableSourceMember.isCobolSourceType("SQLRPGLE"));
        assertFalse(EditableSourceMember.isCobolSourceType(null));
    }

    @Test
    public void testIsPositionable() {

        assertTrue(EditableSourceStreamFile.isPositionable("/home/dev/test.rpgle"));
        assertTrue(EditableSourceStreamFile.isPositionable("/home/dev/test.RPGLEINC"));
        assertFalse(EditableSourceStreamFile.isPositionable("/home/dev/test.cblle"));
        assertFalse(EditableSourceStreamFile.isPositionable("/home/dev/test.SQLCBLLE"));
        assertFalse(EditableSourceStreamFile.isPositionable("/home/dev/test.cbl"));
        assertFalse(EditableSourceStreamFile.isPositionable("/home/dev/test.sqlrpgle"));
        assertFalse(EditableSourceStreamFile.isPositionable(null));
    }

    @Test
    public void testGetLineNumberOfStreamFile() {

        assertEquals(11, EditableSourceStreamFile.getLineNumber(11));
        assertEquals(999999, EditableSourceStreamFile.getLineNumber(999999));
        assertEquals(-1, EditableSourceStreamFile.getLineNumber(3000004));
    }

    private int findLine(String aLines, int aSequenceNumber) throws IOException {

        return EditableSourceMember.findSequentialLineNumber(new BufferedReader(new StringReader(aLines)), aSequenceNumber);
    }
}
