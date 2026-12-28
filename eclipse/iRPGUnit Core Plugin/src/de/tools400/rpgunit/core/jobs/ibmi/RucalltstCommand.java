/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.jobs.ibmi;

import java.util.List;

/**
 * Text of a command <code>RUCALLTST</code>, that is equivalent to a call of
 * <code>RUPGMRMT</code> by the plug-in. It is saved with the result user space
 * for the reader of a bug report and is never executed.
 */
public final class RucalltstCommand {

    private static final String COMMAND = "RUCALLTST"; //$NON-NLS-1$

    private static final char QUOTE = '\'';

    private final StringBuilder text = new StringBuilder(COMMAND);

    /**
     * Adds a parameter with a value, that is added as it is, e.g. a special
     * value or a name.
     *
     * @param aKeyword keyword of the parameter
     * @param aValue value of the parameter
     * @return this command
     */
    public RucalltstCommand add(String aKeyword, String aValue) {
        return addValues(aKeyword, aValue);
    }

    /**
     * Adds a parameter with a list of values, that are added as they are.
     *
     * @param aKeyword keyword of the parameter
     * @param aValues values of the parameter
     * @return this command
     */
    public RucalltstCommand addList(String aKeyword, String[] aValues) {
        return addValues(aKeyword, aValues);
    }

    /**
     * Adds a parameter with a value in quotes, e.g. a path. A quote in the
     * value is doubled.
     *
     * @param aKeyword keyword of the parameter
     * @param aValue value of the parameter
     * @return this command
     */
    public RucalltstCommand addQuoted(String aKeyword, String aValue) {
        return addValues(aKeyword, quote(aValue));
    }

    /**
     * Adds a parameter with a list of values in quotes, e.g. names in mixed
     * case. A quote in a value is doubled.
     *
     * @param aKeyword keyword of the parameter
     * @param aValues values of the parameter
     * @return this command
     */
    public RucalltstCommand addQuotedList(String aKeyword, List<String> aValues) {
        String[] tValues = new String[aValues.size()];
        for (int i = 0; i < tValues.length; i++) {
            tValues[i] = quote(aValues.get(i));
        }
        return addValues(aKeyword, tValues);
    }

    private RucalltstCommand addValues(String aKeyword, String... aValues) {
        text.append(' ').append(aKeyword).append('(');
        for (int i = 0; i < aValues.length; i++) {
            if (i > 0) {
                text.append(' ');
            }
            text.append(aValues[i]);
        }
        text.append(')');
        return this;
    }

    private static String quote(String aValue) {
        String tDoubledQuotes = aValue.replace(String.valueOf(QUOTE), String.valueOf(QUOTE) + QUOTE);
        return QUOTE + tDoubledQuotes + QUOTE;
    }

    @Override
    public String toString() {
        return text.toString();
    }
}
