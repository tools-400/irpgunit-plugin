/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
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

/**
 * Level of a log event (outcome {@link Outcome#LOG}), written by the procedures
 * <code>logDebug()</code>, <code>logInfo()</code> and <code>logWarning()</code>
 * of a test suite. The id is the value of the field <code>logLevel</code> of
 * the event in the result user space (version 7).
 */
public enum LogLevel {
    DEBUG ("D", Messages.LogLevel_Debug, RPGUnitCorePlugin.IMAGE_LOG_DEBUG),
    INFO ("I", Messages.LogLevel_Info, RPGUnitCorePlugin.IMAGE_LOG_INFO),
    WARNING ("W", Messages.LogLevel_Warning, RPGUnitCorePlugin.IMAGE_LOG_WARNING);

    private String id;
    private String label;
    private String imageId;

    private static Map<String, LogLevel> logLevels;

    static {
        logLevels = new HashMap<>();
        for (LogLevel logLevel : LogLevel.values()) {
            logLevels.put(logLevel.id, logLevel);
        }
    }

    private LogLevel(String id, String label, String imageId) {
        this.id = id;
        this.label = label;
        this.imageId = imageId;
    }

    public String getId() {
        return id;
    }

    public String getLabel() {
        return label;
    }

    public Image getImage() {
        return RPGUnitCorePlugin.getDefault().getImageRegistry().get(imageId);
    }

    /**
     * Returns the log level of a given id.
     *
     * @param anId id as written by RUPGMRMT: <code>D</code>, <code>I</code> or
     *        <code>W</code>
     * @return the log level or <code>null</code> for an unknown id
     */
    public static LogLevel find(String anId) {
        return logLevels.get(anId);
    }
}
