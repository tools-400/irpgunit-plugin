/*******************************************************************************
 * Copyright (c) 2013-2025 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.model.local;

import org.eclipse.core.runtime.IProgressMonitor;
import org.eclipse.core.runtime.NullProgressMonitor;
import org.eclipse.osgi.util.NLS;
import org.eclipse.rse.core.RSECorePlugin;
import org.eclipse.rse.core.subsystems.ISubSystem;
import org.eclipse.rse.files.ui.resources.ISystemTextEditor;
import org.eclipse.rse.files.ui.resources.SystemEditableRemoteFile;
import org.eclipse.rse.subsystems.files.core.subsystems.IRemoteFile;
import org.eclipse.ui.IEditorDescriptor;
import org.eclipse.ui.IEditorPart;
import org.eclipse.ui.PlatformUI;

import com.ibm.etools.iseries.subsystems.ifs.files.IFSFileServiceSubSystem;
import com.ibm.etools.iseries.subsystems.qsys.api.IBMiConnection;

import de.tools400.rpgunit.core.Messages;
import de.tools400.rpgunit.core.RPGUnitCorePlugin;
import de.tools400.rpgunit.core.ui.UIUtils;

public class EditableSourceStreamFile implements IEditableSource {

    /**
     * The statement number of a line of an included stream file is the number
     * of the file times 1000000 plus the line, e.g. <code>3000004</code>.
     */
    private static final int FIRST_INCLUDED_FILE = 1000000;

    private IBMiConnection connection;

    private String sourceStreamFile;

    private EditableSourceStreamFile(IBMiConnection aConnection, String aSourceStreamFile) {
        connection = aConnection;
        sourceStreamFile = aSourceStreamFile;
    }

    public static EditableSourceStreamFile getSourceStreamFile(IBMiConnection aConnection, String aSourceStreamFile) {
        if (aConnection == null || !isStreamFileSet(aSourceStreamFile)) {
            return null;
        }
        return new EditableSourceStreamFile(aConnection, aSourceStreamFile);
    }

    private static boolean isStreamFileSet(String aSourceStreamFile) {
        if (aSourceStreamFile == null) {
            return false;
        }
        if (aSourceStreamFile.length() == 0) {
            return false;
        }
        return true;
    }

    public void edit(int aLineNumber) {

        try {
            String editor = "com.ibm.etools.systems.editor";
            IEditorDescriptor editorDescriptor = PlatformUI.getWorkbench().getEditorRegistry().findEditor(editor);

            SystemEditableRemoteFile tEditableStreamFile = getEditableSourceMember(sourceStreamFile, editorDescriptor);
            if (tEditableStreamFile == null || !tEditableStreamFile.exists()) {
                UIUtils.displayError(NLS.bind(Messages.EditableSourceStreamFile_0, toString()));
                return;
            }
            // Open source in EDIT mode
            tEditableStreamFile.open(UIUtils.getShell(), false);

            // Position the editor like RDi does it for a source member.
            IEditorPart tEditor = tEditableStreamFile.getEditor();
            if (aLineNumber > 0 && tEditor instanceof ISystemTextEditor) {
                ((ISystemTextEditor)tEditor).gotoLine(aLineNumber);
            }
        } catch (Exception e) {
            UIUtils.displayError(NLS.bind(Messages.EditableSourceStreamFile_1, toString(), e.getLocalizedMessage()));
            RPGUnitCorePlugin.logError("Could not open source stream file: " + toString(), e); //$NON-NLS-1$
        } finally {
        }
    }

    /**
     * Returns <code>false</code> for an ILE COBOL and for an SQL source stream
     * file. The statement numbers of ILE COBOL are the statement numbers of the
     * compiler, those of SQL the lines of the source, that the SQL precompiler
     * generated, not lines of the source stream file (issue #4).
     */
    public boolean canPositionToStatement() {

        return isPositionable(sourceStreamFile);
    }

    /**
     * Returns whether the statement numbers of a source stream file are its
     * lines.
     * 
     * @param aSourceStreamFile - path of the source stream file
     * @return <code>false</code> for an ILE COBOL or SQL source stream file
     */
    public static boolean isPositionable(String aSourceStreamFile) {

        if (aSourceStreamFile == null) {
            return false;
        }

        String tPath = aSourceStreamFile.trim().toLowerCase();
        String[] tNotPositionable = new String[] { ".cbl", ".cblle", ".sqlcblle", ".sqlrpgle" }; //$NON-NLS-1$ //$NON-NLS-2$ //$NON-NLS-3$ //$NON-NLS-4$
        for (String tExtension : tNotPositionable) {
            if (tPath.endsWith(tExtension)) {
                return false;
            }
        }

        return true;
    }

    public int getSequentialLineNumber(int aSequenceNumber, IProgressMonitor aMonitor) {

        return getLineNumber(aSequenceNumber);
    }

    /**
     * Returns the line of the source stream file of a statement number.
     * 
     * @param aStatementNumber - statement number of an event
     * @return line number, or -1 for a line of an included stream file
     */
    public static int getLineNumber(int aStatementNumber) {

        if (aStatementNumber >= FIRST_INCLUDED_FILE) {
            return -1;
        }

        return aStatementNumber;
    }

    private SystemEditableRemoteFile getEditableSourceMember(String sourceStreamFile, IEditorDescriptor editorDescriptor) {

        IRemoteFile remoteFile = getRemoteStreamFile(sourceStreamFile);
        SystemEditableRemoteFile editableRemoteFile = new SystemEditableRemoteFile(remoteFile, editorDescriptor);

        return editableRemoteFile;
    }

    private IRemoteFile getRemoteStreamFile(String sourceStreamFile) {

        IRemoteFile remoteFile = null;

        ISubSystem[] sses = RSECorePlugin.getTheSystemRegistry().getSubSystems(connection.getHost());

        for (int i = 0; i < sses.length; i++) {

            if ((sses[i] instanceof IFSFileServiceSubSystem)) {

                IFSFileServiceSubSystem fileServiceSubSystem = (IFSFileServiceSubSystem)sses[i];

                NullProgressMonitor monitor = new NullProgressMonitor();

                try {

                    remoteFile = fileServiceSubSystem.getRemoteFileObject(sourceStreamFile, monitor);

                } catch (Exception e) {
                    RPGUnitCorePlugin.logError("Could not get the remote stream file: " + sourceStreamFile, e); //$NON-NLS-1$
                }

                break;

            }

        }

        return remoteFile;
    }

    @Override
    public String toString() {
        return sourceStreamFile;
    }
}
