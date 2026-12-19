/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.exceptions;

import de.tools400.rpgunit.core.Messages;

/**
 * Thrown, when a field of the result user space contains a value that the
 * plug-in does not know, e.g. an unknown outcome or log level.
 */
public class InvalidUserSpaceException extends RuntimeException {

    private static final long serialVersionUID = -2465393618470951306L;

    private String value;
    private String field;
    private int offset;
    private String testCase;

    /**
     * Creates the exception.
     *
     * @param aValue value read from the user space
     * @param aField name of the field, e.g.
     *        <code>tmpl_testCase_v6.outcome</code>
     * @param anOffset offset of the field in the user space
     * @param aTestCase name of the test case the field belongs to
     * @param aCause exception of the model that rejected the value
     */
    public InvalidUserSpaceException(String aValue, String aField, int anOffset, String aTestCase, Throwable aCause) {
        super(aCause);
        this.value = aValue;
        this.field = aField;
        this.offset = anOffset;
        this.testCase = aTestCase;
    }

    public String getValue() {
        return value;
    }

    public String getField() {
        return field;
    }

    public int getOffset() {
        return offset;
    }

    public String getTestCase() {
        return testCase;
    }

    @Override
    public String getMessage() {
        return Messages.bind(Messages.Invalid_value_A_of_field_B_at_offset_C_of_test_case_D,
            new Object[] { value, field, Integer.toString(offset), testCase });
    }
}
