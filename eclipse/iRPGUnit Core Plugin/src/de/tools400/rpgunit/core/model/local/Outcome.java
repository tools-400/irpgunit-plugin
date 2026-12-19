/*******************************************************************************
 * Copyright (c) 2013-2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.model.local;

import java.util.HashMap;
import java.util.Map;

import org.eclipse.swt.graphics.Image;

import de.tools400.rpgunit.core.Messages;
import de.tools400.rpgunit.core.RPGUnitCorePlugin;
import de.tools400.rpgunit.core.jobs.ibmi.RPGUnitTestRunner;

/**
 * Outcome of a test suite, a test case or an event of a test case.
 * <p>
 * The weight orders the outcomes: the outcome of a test suite is the outcome
 * with the highest weight of its test cases ({@link #max(Outcome, Outcome)}).
 * {@link #LOG} is the outcome of a log event only. It has the lowest weight and
 * is never the outcome of a test case ({@link #isTestCaseOutcome()}).
 */
public enum Outcome {
    NOT_YET_RUN (Messages.NOT_YET_RUN, RPGUnitTestRunner.RUNNER_OUTCOME_NOT_YET_RUN, 7, RPGUnitCorePlugin.IMAGE_TEST_NOT_YET_RUN, true),
    CANCELED (Messages.CANCELED, RPGUnitTestRunner.RUNNER_OUTCOME_CANCELED, 6, RPGUnitCorePlugin.IMAGE_TEST_CANCELED, true),
    ERROR (Messages.ERROR, RPGUnitTestRunner.RUNNER_OUTCOME_ERROR, 5, RPGUnitCorePlugin.IMAGE_TEST_ERROR, true),
    FAILURE (Messages.FAILED, RPGUnitTestRunner.RUNNER_OUTCOME_FAILED, 4, RPGUnitCorePlugin.IMAGE_TEST_FAILED, true),
    SKIPPED (Messages.SKIPPED, RPGUnitTestRunner.RUNNER_OUTCOME_SKIPPED, 3, RPGUnitCorePlugin.IMAGE_TEST_SKIPPED, true),
    SUCCESS (Messages.SUCCESS, RPGUnitTestRunner.RUNNER_OUTCOME_SUCCESS, 2, RPGUnitCorePlugin.IMAGE_TEST_SUCCESS, true),
    LOG (Messages.LOG, RPGUnitTestRunner.RUNNER_OUTCOME_LOG, 1, RPGUnitCorePlugin.IMAGE_LOG_INFO, false);

    private String label;
    private String id;
    private int weight;
    private String imageId;
    private boolean isTestCaseOutcome;

    private static Map<String, Outcome> outcomes;

    static {
        outcomes = new HashMap<>();
        for (Outcome outcome : Outcome.values()) {
            outcomes.put(outcome.id, outcome);
        }
    }

    private Outcome(String label, String id, int weight, String imageId, boolean isTestCaseOutcome) {
        this.label = label;
        this.id = id;
        this.weight = weight;
        this.imageId = imageId;
        this.isTestCaseOutcome = isTestCaseOutcome;
    }

    public String getLabel() {
        return label;
    }

    public String getId() {
        return id;
    }

    /**
     * Returns the image of the outcome. Log events show the image of their log
     * level ({@link LogLevel#getImage()}); the image of {@link #LOG} is the one
     * of {@link LogLevel#INFO}.
     *
     * @return image of the outcome
     */
    public Image getImage() {
        return RPGUnitCorePlugin.getDefault().getImageRegistry().get(imageId);
    }

    /**
     * Returns whether a test case may have this outcome.
     *
     * @return <code>false</code> for {@link #LOG}, else <code>true</code>
     */
    public boolean isTestCaseOutcome() {
        return isTestCaseOutcome;
    }

    public static Outcome find(String id) {
        return outcomes.get(id);
    }

    public static Outcome max(Outcome outcome1, Outcome outcome2) {

        if (outcome1 == null) {
            return outcome2;
        } else if (outcome2 == null) {
            return outcome1;
        } else {
            if (outcome1.weight > outcome2.weight) {
                return outcome1;
            } else {
                return outcome2;
            }
        }
    }

}
