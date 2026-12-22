/*******************************************************************************
 * Copyright (c) 2013-2025 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.model.local;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;

import org.eclipse.core.resources.IFile;
import org.eclipse.core.runtime.CoreException;
import org.eclipse.core.runtime.IProgressMonitor;
import org.eclipse.osgi.util.NLS;
import org.eclipse.rse.services.clientserver.messages.SystemMessageException;
import org.eclipse.rse.subsystems.files.core.SystemIFileProperties;
import org.eclipse.rse.ui.view.ISystemEditableRemoteObject;
import org.eclipse.ui.PlatformUI;

import com.ibm.etools.iseries.rse.ui.resources.QSYSEditableRemoteSourceFileMember;
import com.ibm.etools.iseries.rse.ui.resources.QSYSEditorUtils;
import com.ibm.etools.iseries.services.qsys.api.IQSYSMember;
import com.ibm.etools.iseries.subsystems.qsys.api.IBMiConnection;

import de.tools400.rpgunit.core.Messages;
import de.tools400.rpgunit.core.RPGUnitCorePlugin;
import de.tools400.rpgunit.core.ui.UIUtils;

public class EditableSourceMember implements IEditableSource {

    /**
     * Length of the sequence number at the start of a line of the local copy of
     * a source member, e.g. <code>000101</code> for <code>0001.01</code>.
     */
    private static final int SEQUENCE_NUMBER_LENGTH = 6;

    private IBMiConnection connection;

    private String sourceFile;

    private String sourceLibrary;

    private String sourceMember;

    /**
     * Member, whose editor the search for the line has opened, because the
     * local copy has pending changes. <code>edit()</code> only positions it.
     */
    private QSYSEditableRemoteSourceFileMember openedMember;

    private EditableSourceMember(IBMiConnection aConnection, String aSourceFile, String aSourceLibrary, String aSourceMember) {
        connection = aConnection;
        sourceFile = aSourceFile;
        sourceLibrary = aSourceLibrary;
        sourceMember = aSourceMember;
    }

    public static EditableSourceMember getSourceMember(IBMiConnection aConnection, String aSourceFile, String aSourceLibrary, String aSourceMember) {
        if (aConnection == null || !isMemberSet(aSourceFile, aSourceLibrary, aSourceMember)) {
            return null;
        }
        return new EditableSourceMember(aConnection, aSourceFile, aSourceLibrary, aSourceMember);
    }

    private static boolean isMemberSet(String aSourceFile, String aSourceLibrary, String aSourceMember) {
        if (aSourceFile == null || aSourceLibrary == null || aSourceMember == null) {
            return false;
        }
        if (aSourceFile.length() == 0 || aSourceLibrary.length() == 0 || aSourceMember.length() == 0) {
            return false;
        }
        return true;
    }

    public void edit(int aLineNumber) {

        try {
            QSYSEditableRemoteSourceFileMember tOpenedMember = openedMember;
            openedMember = null;
            if (tOpenedMember != null && isEditorFound(tOpenedMember)) {
                tOpenedMember.openEditor(aLineNumber);
                return;
            }

            QSYSEditableRemoteSourceFileMember tEditableMember = getEditableSourceMember();
            if (tEditableMember == null || !tEditableMember.exists()) {
                UIUtils.displayError(NLS.bind(Messages.EditableSourceMember_0, toString()));
                return;
            }
            if (hasPendingChanges(tEditableMember) && isEditorFound(tEditableMember)) {
                // RDi would ask again, whether to keep the pending changes.
                tEditableMember.openEditor(aLineNumber);
                return;
            }
            // Open source in EDIT mode
            tEditableMember.open(UIUtils.getShell(), false, aLineNumber);
        } catch (Exception e) {
            UIUtils.displayError(NLS.bind(Messages.EditableSourceMember_1, toString(), e.getLocalizedMessage()));
            RPGUnitCorePlugin.logError("Could not open source member: " + toString(), e); //$NON-NLS-1$
        } finally {
        }
    }

    /**
     * Returns <code>false</code> for an ILE COBOL source member: its statement
     * numbers are the statement numbers of the compiler, not lines of the
     * source (issue #4).
     */
    public boolean canPositionToStatement() {

        try {
            IQSYSMember tMember = connection.getMember(sourceLibrary, sourceFile, sourceMember, null);
            if (tMember != null && isCobolSourceType(tMember.getType())) {
                return false;
            }
        } catch (Exception e) {
            RPGUnitCorePlugin.logError("Failed to get the source type of member: " + toString(), e); //$NON-NLS-1$
        }

        return true;
    }

    /**
     * Returns whether a source type is the type of an ILE COBOL source member.
     * 
     * @param aSourceType - source type, e.g. <code>CBLLE</code>
     * @return <code>true</code> for an ILE COBOL source type
     */
    public static boolean isCobolSourceType(String aSourceType) {

        if (aSourceType == null) {
            return false;
        }

        String tSourceType = aSourceType.trim().toUpperCase();

        return "CBLLE".equals(tSourceType) || "SQLCBLLE".equals(tSourceType); //$NON-NLS-1$ //$NON-NLS-2$
    }

    public int getSequentialLineNumber(int aSequenceNumber, IProgressMonitor aMonitor) {

        InputStream tInpStream = null;
        BufferedReader tReader = null;

        try {

            int tLineNumber = -1;

            QSYSEditableRemoteSourceFileMember tEditableMember = getEditableSourceMember();
            if (tEditableMember == null) {
                return tLineNumber;
            }

            // The local copy gets its lines with the first download. A member,
            // that is open in an editor, has its local copy already.
            if (!isOpenInEditor(tEditableMember)) {
                if (hasPendingChanges(tEditableMember)) {
                    // RDi asks, whether to keep the pending changes, for the
                    // download and again for the editor. Hence open the editor
                    // at once and look for the line in the selected version.
                    tEditableMember.open(false, 1, aMonitor);
                    if (tEditableMember.getEditorPart() == null) {
                        aMonitor.setCanceled(true);
                        return tLineNumber;
                    }
                    openedMember = tEditableMember;
                } else {
                    tEditableMember.download(aMonitor);
                }
            }

            IFile tLocalResource = tEditableMember.getAndCreateLocalResource();
            if (tLocalResource == null) {
                return tLineNumber;
            }

            tInpStream = tLocalResource.getContents();
            tReader = new BufferedReader(new InputStreamReader(tInpStream));

            return findSequentialLineNumber(tReader, aSequenceNumber);

        } catch (Exception e) {
            if (!aMonitor.isCanceled()) {
                RPGUnitCorePlugin.logError("Failed to get sequential source line number for member: " + toString(), e); //$NON-NLS-1$
            }
        } finally {
            try {
                if (tReader != null) {
                    tReader.close();
                }
            } catch (IOException e) {
            }
            try {
                if (tInpStream != null) {
                    tInpStream.close();
                }
            } catch (IOException e) {
            }
        }

        return -1;
    }

    /**
     * Returns whether the local copy of a member has changes, that have not
     * been saved to the remote member, e.g. because the upload failed.
     *
     * @param anEditableMember - member to check
     * @return <code>true</code>, if the local copy has pending changes
     */
    private boolean hasPendingChanges(QSYSEditableRemoteSourceFileMember anEditableMember) {

        IFile tLocalResource = anEditableMember.getLocalResource();

        return tLocalResource != null && tLocalResource.exists() && new SystemIFileProperties(tLocalResource).getDirty();
    }

    /**
     * Returns whether a member is open in an editor. Asks in the UI thread,
     * because RDi looks for the editor in the active workbench window. If the
     * question fails, the member counts as open, so that it is not downloaded.
     *
     * @param anEditableMember - member to check
     * @return <code>true</code>, if the member is open in an editor
     */
    private boolean isOpenInEditor(final QSYSEditableRemoteSourceFileMember anEditableMember) {

        final boolean[] tIsOpen = new boolean[] { true };
        PlatformUI.getWorkbench().getDisplay().syncExec(new Runnable() {
            @Override
            public void run() {
                try {
                    tIsOpen[0] = isEditorFound(anEditableMember) || anEditableMember.checkOpenInEditor() != ISystemEditableRemoteObject.NOT_OPEN;
                } catch (CoreException e) {
                    RPGUnitCorePlugin.logError("Failed to check, whether member is open in an editor: " + EditableSourceMember.this, e); //$NON-NLS-1$
                }
            }
        });

        return tIsOpen[0];
    }

    /**
     * Returns whether the active page has an editor for a member, in edit or in
     * browse mode. Unlike <code>checkOpenInEditor()</code> of RDi it does not
     * ask, whether to save the changes of an editor in browse mode. Has to be
     * called in the UI thread.
     *
     * @param anEditableMember - member to check
     * @return <code>true</code>, if the active page has an editor for the
     *         member
     */
    private boolean isEditorFound(QSYSEditableRemoteSourceFileMember anEditableMember) {
        return QSYSEditorUtils.findEditor(anEditableMember.getLocalResource()) != null;
    }

    /**
     * Returns the number of the line, whose sequence number is a given sequence
     * number. The sequence number is the first 6 characters of a line of the
     * local copy of a source member. Lines without a sequence number are
     * skipped.
     * 
     * @param aReader - lines of the local copy of the source member
     * @param aSequenceNumber - sequence number, e.g. <code>101</code> for
     *        <code>0001.01</code>
     * @return line number, starting at 1, or -1, if no line has the sequence
     *         number
     * @throws IOException
     */
    public static int findSequentialLineNumber(BufferedReader aReader, int aSequenceNumber) throws IOException {

        int tCount = 0;
        String tLine;
        while ((tLine = aReader.readLine()) != null) {
            tCount++;
            if (tLine.length() < SEQUENCE_NUMBER_LENGTH) {
                continue;
            }
            String tSequenceNumber = tLine.substring(0, SEQUENCE_NUMBER_LENGTH);
            if (!isDigits(tSequenceNumber)) {
                continue;
            }
            if (Integer.parseInt(tSequenceNumber) == aSequenceNumber) {
                return tCount;
            }
        }

        return -1;
    }

    private static boolean isDigits(String aText) {

        for (int i = 0; i < aText.length(); i++) {
            if (!Character.isDigit(aText.charAt(i))) {
                return false;
            }
        }

        return true;
    }

    private QSYSEditableRemoteSourceFileMember getEditableSourceMember() throws SystemMessageException, InterruptedException {

        IQSYSMember tMember = connection.getMember(sourceLibrary, sourceFile, sourceMember, null);
        if (tMember == null || !tMember.exists()) {
            return null;
        }

        return new QSYSEditableRemoteSourceFileMember(tMember);
    }

    @Override
    public String toString() {
        return sourceLibrary + "/" + sourceFile + "." + sourceMember; //$NON-NLS-1$ //$NON-NLS-2$
    }
}
