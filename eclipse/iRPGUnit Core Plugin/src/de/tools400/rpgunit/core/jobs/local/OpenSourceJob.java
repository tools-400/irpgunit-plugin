/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.jobs.local;

import org.eclipse.core.runtime.IProgressMonitor;
import org.eclipse.core.runtime.IStatus;
import org.eclipse.core.runtime.Status;
import org.eclipse.core.runtime.jobs.Job;
import org.eclipse.osgi.util.NLS;
import org.eclipse.swt.widgets.Shell;
import org.eclipse.ui.PlatformUI;

import de.tools400.rpgunit.core.Messages;
import de.tools400.rpgunit.core.model.local.IEditableSource;
import de.tools400.rpgunit.core.preferences.Preferences;
import de.tools400.rpgunit.core.ui.warning.WarningMessage;

/**
 * Opens a source at the line of a statement. The job searches the line in the
 * background, because a source member may have to be downloaded first, like RDi
 * downloads a member in a job, before it opens it. Then it opens the editor in
 * the UI thread (issue #4).
 */
public class OpenSourceJob extends Job {

    private Shell shell;

    private IEditableSource editableSource;

    private int statementNumber;

    /**
     * Constructs an OpenSourceJob object.
     *
     * @param aShell - parent shell of the warning, may be <code>null</code>
     * @param anEditableSource - source to open
     * @param aStatementNumber - statement number of the event
     */
    public OpenSourceJob(Shell aShell, IEditableSource anEditableSource, int aStatementNumber) {
        super(NLS.bind(Messages.OpenSourceJob_Opening_source_A, anEditableSource));
        shell = aShell;
        editableSource = anEditableSource;
        statementNumber = aStatementNumber;
    }

    @Override
    protected IStatus run(IProgressMonitor aMonitor) {

        int tLineNumber = 1;
        if (statementNumber > 0 && editableSource.canPositionToStatement()) {
            tLineNumber = editableSource.getSequentialLineNumber(statementNumber, aMonitor);
        }

        if (aMonitor.isCanceled()) {
            return Status.CANCEL_STATUS;
        }

        final int tLineNumberToOpen = tLineNumber;
        PlatformUI.getWorkbench().getDisplay().asyncExec(new Runnable() {
            @Override
            public void run() {
                editableSource.edit(tLineNumberToOpen);

                if (tLineNumberToOpen == -1) {
                    WarningMessage.openWarning(shell, Preferences.WARN_MESSAGE_SRC_OPTION,
                        Messages.Source_line_number_not_found_Did_you_compile_the_source_member_with_OPTION_SRCSTMT);
                }
            }
        });

        return Status.OK_STATUS;
    }
}
