/*******************************************************************************
 * Copyright (c) 2013-2025 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.model.local;

import org.eclipse.core.runtime.IProgressMonitor;

public interface IEditableSource {

    /**
     * Returns whether the statement number of an event is a line of the source,
     * so that the editor can be positioned to it.
     * 
     * @return <code>true</code>, if the editor can be positioned
     */
    public boolean canPositionToStatement();

    /**
     * Returns the line of the source of a statement number. Runs in a job,
     * because it may download the source first, or open it, if the local copy
     * has pending changes. If the source is not opened then, e.g. because the
     * user cancels it, the monitor is canceled.
     *
     * @param aSequenceNumber - statement number of an event
     * @param aMonitor - progress monitor of the job
     * @return line number, or -1, if the line is not found
     */
    public int getSequentialLineNumber(int aSequenceNumber, IProgressMonitor aMonitor);

    public void edit(int aLineNumber);

}
