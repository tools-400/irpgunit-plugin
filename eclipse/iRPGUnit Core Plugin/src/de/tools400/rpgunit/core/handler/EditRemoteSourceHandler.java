/*******************************************************************************
 * Copyright (c) 2013-2024 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.handler;

import java.util.Iterator;

import org.eclipse.core.commands.ExecutionEvent;
import org.eclipse.core.commands.ExecutionException;
import org.eclipse.jface.dialogs.MessageDialog;
import org.eclipse.jface.viewers.IStructuredSelection;
import org.eclipse.swt.widgets.Shell;

import de.tools400.rpgunit.core.Messages;
import de.tools400.rpgunit.core.jobs.local.OpenSourceJob;
import de.tools400.rpgunit.core.model.local.IEditableSource;
import de.tools400.rpgunit.core.model.local.IUnitTestItemWithSourceMember;
import de.tools400.rpgunit.core.preferences.Preferences;

public class EditRemoteSourceHandler extends AbstractUnitTestsHandler {

    private Shell shell;

    @Override
    public Object execute(ExecutionEvent anEvent) throws ExecutionException {

        shell = getView(anEvent).getSite().getShell();

        IStructuredSelection tSelection = getView(anEvent).getSelectedItems();
        editSourceMember(tSelection);
        return null;
    }

    public void editSourceMember(IStructuredSelection tSelection) {
        for (Iterator<?> tIterator = tSelection.iterator(); tIterator.hasNext();) {
            Object tElement = tIterator.next();

            if (tElement instanceof IUnitTestItemWithSourceMember) {
                IUnitTestItemWithSourceMember tUnitTestItemWithSource = (IUnitTestItemWithSourceMember)tElement;

                if (!tUnitTestItemWithSource.isSourceAvailable()) {
                    MessageDialog.openError(shell, Messages.ERROR, Messages.Cannot_open_source_No_source_information_available);
                    return;
                }

                IEditableSource tEditableSource = tUnitTestItemWithSource.getEditableSource();

                if (tEditableSource != null) {
                    if (Preferences.getInstance().shallPositionToLine()) {
                        OpenSourceJob tJob = new OpenSourceJob(shell, tEditableSource, tUnitTestItemWithSource.getStatementNumber());
                        tJob.schedule();
                    } else {
                        tEditableSource.edit(1);
                    }
                }
            }
        }
    }
}
