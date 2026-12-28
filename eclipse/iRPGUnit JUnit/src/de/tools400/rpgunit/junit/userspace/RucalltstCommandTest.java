/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.junit.userspace;

import static org.junit.Assert.assertEquals;

import java.util.Arrays;

import org.junit.Test;

import de.tools400.rpgunit.core.jobs.ibmi.RucalltstCommand;

/**
 * Tests of {@link RucalltstCommand}, the command that is saved with a result
 * user space.
 */
public class RucalltstCommandTest {

    @Test
    public void testSpecialValuesAndNames() {

        RucalltstCommand command = new RucalltstCommand().add("TSTPGM", "MYLIB/MYSUITE").add("TSTPRC", "*ALL")
            .addList("LIBL", new String[] { "*JOBD" }).add("JOBD", "*DFT");

        assertEquals("RUCALLTST TSTPGM(MYLIB/MYSUITE) TSTPRC(*ALL) LIBL(*JOBD) JOBD(*DFT)", command.toString());
    }

    /**
     * Names of procedures keep their case in quotes; a quote is doubled.
     */
    @Test
    public void testQuotedValues() {

        RucalltstCommand command = new RucalltstCommand().addQuotedList("TSTPRC", Arrays.asList("test_a", "it's")).addQuoted("XMLSTMF",
            "/tmp/iRPGUnit_<TSTPGM>-%F.%T.log");

        assertEquals("RUCALLTST TSTPRC('test_a' 'it''s') XMLSTMF('/tmp/iRPGUnit_<TSTPGM>-%F.%T.log')", command.toString());
    }

    @Test
    public void testListOfLibraries() {

        RucalltstCommand command = new RucalltstCommand().addList("LIBL", new String[] { "MYLIB", "RPGUNIT", "QGPL" });

        assertEquals("RUCALLTST LIBL(MYLIB RPGUNIT QGPL)", command.toString());
    }
}
