/*******************************************************************************
 * Copyright (c) 2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.ui.view;

import java.io.File;
import java.util.ArrayList;
import java.util.List;

import org.eclipse.jface.action.Action;
import org.eclipse.jface.dialogs.MessageDialog;
import org.eclipse.jface.viewers.LabelProvider;
import org.eclipse.jface.window.Window;
import org.eclipse.swt.widgets.Shell;
import org.eclipse.ui.dialogs.ElementListSelectionDialog;

import de.tools400.rpgunit.core.jobs.ibmi.userspace.UserSpaceFile;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;
import de.tools400.rpgunit.core.utils.ExceptionHelper;

/**
 * Entry of the context menu of the view in the hidden test mode: loads results
 * of test suites from the files of the folder named by the system property
 * {@value UserSpaceFile#FAKE_USER_SPACE_DIR} into the view, so that the view
 * can be checked without an IBM i. The view adds the entry only in the test
 * mode; its texts are therefore not translated.
 */
public class LoadUserSpaceFileAction extends Action {

    private static final String TITLE = "Load test result from file"; //$NON-NLS-1$

    private final RPGUnitView view;

    public LoadUserSpaceFileAction(RPGUnitView aView) {
        super(TITLE + "...", Action.AS_PUSH_BUTTON); //$NON-NLS-1$
        view = aView;
    }

    @Override
    public void run() {

        Shell tShell = view.getSite().getShell();
        File tFolder = UserSpaceFile.getFakeUserSpaceDir();
        if (tFolder == null) {
            return;
        }

        String[] tNames = UserSpaceFile.listNames(tFolder);
        if (tNames.length == 0) {
            MessageDialog.openInformation(tShell, TITLE, "No files *.bin in folder " + tFolder.getPath() + "."); //$NON-NLS-1$ //$NON-NLS-2$
            return;
        }

        ElementListSelectionDialog tDialog = new ElementListSelectionDialog(tShell, new LabelProvider());
        tDialog.setTitle(TITLE);
        tDialog.setMessage("Test results of folder " + tFolder.getPath() + ":"); //$NON-NLS-1$ //$NON-NLS-2$
        tDialog.setElements(tNames);
        tDialog.setMultipleSelection(true);
        if (tDialog.open() != Window.OK) {
            return;
        }

        List<UnitTestSuite> tUnitTestSuites = new ArrayList<>();
        for (Object tName : tDialog.getResult()) {
            try {
                UserSpaceFile tFile = UserSpaceFile.read(tFolder, (String)tName);
                tUnitTestSuites.add(tFile.parse(tFile.createServiceProgram()));
            } catch (Exception e) {
                MessageDialog.openError(tShell, TITLE, tName + ": " + ExceptionHelper.getLocalizedMessage(e)); //$NON-NLS-1$
                return;
            }
        }

        view.setInput(tUnitTestSuites.toArray(new UnitTestSuite[tUnitTestSuites.size()]), false);
    }
}
