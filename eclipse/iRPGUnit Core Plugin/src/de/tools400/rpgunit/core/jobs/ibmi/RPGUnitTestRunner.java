/*******************************************************************************
 * Copyright (c) 2013-2026 iRPGUnit Project Team
 * All rights reserved. This program and the accompanying materials
 * are made available under the terms of the Common Public License v1.0
 * which accompanies this distribution, and is available at
 * http://www.eclipse.org/legal/cpl-v10.html
 *******************************************************************************/

package de.tools400.rpgunit.core.jobs.ibmi;

import java.io.File;
import java.text.SimpleDateFormat;
import java.time.OffsetDateTime;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.Date;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import com.ibm.as400.access.AS400;
import com.ibm.as400.access.AS400Bin4;
import com.ibm.as400.access.AS400Message;
import com.ibm.as400.access.Job;
import com.ibm.as400.access.JobLog;
import com.ibm.as400.access.MessageFile;
import com.ibm.as400.access.MessageQueue;
import com.ibm.as400.access.ObjectList;
import com.ibm.as400.access.ProgramCall;
import com.ibm.as400.access.ProgramParameter;
import com.ibm.as400.access.QSYSObjectPathName;
import com.ibm.as400.access.QueuedMessage;
import com.ibm.as400.access.UserSpace;
import com.ibm.etools.iseries.subsystems.qsys.api.IBMiConnection;
import com.ibm.etools.iseries.subsystems.qsys.commands.QSYSCommandSubSystem;

import de.tools400.rpgunit.core.Messages;
import de.tools400.rpgunit.core.RPGUnitCorePlugin;
import de.tools400.rpgunit.core.handler.UnitTestException;
import de.tools400.rpgunit.core.helpers.QueuedMessageHelper;
import de.tools400.rpgunit.core.helpers.StringHelper;
import de.tools400.rpgunit.core.jobs.ibmi.userspace.UnitTestResultParser;
import de.tools400.rpgunit.core.jobs.ibmi.userspace.UserSpaceFile;
import de.tools400.rpgunit.core.model.ibmi.I5Library;
import de.tools400.rpgunit.core.model.ibmi.I5LibraryList;
import de.tools400.rpgunit.core.model.ibmi.I5Object;
import de.tools400.rpgunit.core.model.ibmi.I5ObjectName;
import de.tools400.rpgunit.core.model.ibmi.I5ServiceProgram;
import de.tools400.rpgunit.core.model.local.UnitTestSuite;
import de.tools400.rpgunit.core.preferences.Preferences;

public class RPGUnitTestRunner extends AbstractUnitTestRunner implements IUnitTestRunner {

    private static final String NEW_LINE = "\n"; //$NON-NLS-1$

    public static final String RUNNER_OUTCOME_NOT_YET_RUN = "*";
    public static final String RUNNER_OUTCOME_CANCELED = "C";
    public static final String RUNNER_OUTCOME_SUCCESS = "S";
    public static final String RUNNER_OUTCOME_FAILED = "F";
    public static final String RUNNER_OUTCOME_ERROR = "E";
    public static final String RUNNER_OUTCOME_SKIPPED = "K";
    public static final String RUNNER_OUTCOME_LOG = "L";

    UnitTestSuite testResult = null;

    /*
     * Remote test driver: Object properties.
     */

    /**
     * Name of the remote test suite driver program.
     */
    private static final String PROGRAM = "RUPGMRMT"; //$NON-NLS-1$

    /**
     * Type of the remote test suite driver program.
     */
    private static final String TYPE = "*PGM"; //$NON-NLS-1$

    /*
     * Remote test driver: Parameter list.
     */

    /**
     * Return code, 1. parameter of the test suite.
     */
    private static final int PARM_RETURN_CODE = 0;

    /**
     * User Space, 2. parameter of the test suite driver program.
     */
    private static final int PARM_USER_SPACE = 1;

    /**
     * Test suite service program, 3. parameter of the test suite driver
     * program.
     */
    private static final int PARM_SERVICE_PROGRAM = 2;

    /**
     * Name of the test case to run, 4. parameter of the test suite.
     */
    private static final int PARM_PROCEDURE_NAME = 3;

    /**
     * Order for running the test cases, 5. parameter of the test suite driver
     * program.
     */
    private static final int PARM_ORDER = 4;

    /**
     * Level of details of the test report, 6. parameter of the test suite
     * driver program.
     */
    private static final int PARM_DETAIL = 5;

    /**
     * Specifies whether a report is created, 7. parameter of the test suite
     * driver program.
     */
    private static final int PARM_OUTPUT = 6;

    /**
     * Library list for unit tests, 8. parameter of the test suite.
     */
    private static final int PARM_LIBRARY_LIST = 7;

    /**
     * Qualified name of the job description, 9. parameter of the test suite.
     */
    private static final int PARM_JOB_DESCRIPTION = 8;

    /**
     * Reclaim resources, 10. parameter of the test suite.
     */
    private static final int PARM_RECLAIM_RESOURCES = 9;

    /**
     * Path of the XML stream file that contains the result, 11. parameter of
     * the test suite.
     */
    private static final int PARM_XML_STMF = 10;

    /**
     * Format of the XML output, 12. parameter of the test suite.
     */
    private static final int PARM_XML_TYPE = 11;

    /**
     * Mode of executing assertions, 13. parameter of the test suite driver
     * program.
     */
    private static final int PARM_ASSERT_MODE = 12;

    /**
     * Lowest level of the log messages, that are recorded, 14. parameter of the
     * test suite driver program. Older libraries ignore it.
     */
    private static final int PARM_LOG_LEVEL = 13;

    /**
     * Number of parameters of the remote test driver program.
     */
    private static final int PARM_NUM_ENTRIES = 14;

    /*
     * User space: Properties of the user space object.
     */

    /**
     * Prefix that is used to produce a user space name.
     */
    private static final String USERSPACE_PREFIX = "RU"; //$NON-NLS-1$

    /**
     * Name of the library that contains the result user space.
     */
    private static final String USERSPACE_LIBRARY = "QTEMP"; //$NON-NLS-1$

    /**
     * Type of the result user space object.
     */
    private static final String USERSPACE_OBJ_TYPE = "USRSPC"; //$NON-NLS-1$

    /**
     * User defined attribute of the result user space.
     */
    private static final String USERSPACE_EXT_ATTRIBUTE = "RPGUNIT"; //$NON-NLS-1$

    /**
     * Public authority of the result user space.
     */
    private static final String USERSPACE_AUTHORITY = "*ALL"; //$NON-NLS-1$

    /**
     * Initial size of the result user space.
     */
    private static final int USERSPACE_INITIAL_SIZE = 524288; // 65535

    /**
     * Description of the result user space.
     */
    private static final String USERSPACE_DESCRIPTION = Messages.RPGUnit_Userspace_for_Result_of_Unit_Test;

    /**
     * Length of 'ProcNms_t.name' of member 'TEMPLATES'.
     */
    private static final int PROCNMS_T_NAME_LENGTH = 256;

    /**
     * Special value of command RUCALLTST of parameter 'Test procedure' TSTPRC.
     */
    private static final String TSTPRC_ALL = "*ALL"; //$NON-NLS-1$

    /**
     * Special value of command RUCALLTST of parameter 'XML stream file'
     * XMLSTMF.
     */
    private static final String XMLSTMF_NONE = "*NONE"; //$NON-NLS-1$

    /*
     * Saved result user space: Informational keys of the properties file.
     */

    private static final String INFO_COMMAND = "command"; //$NON-NLS-1$
    private static final String INFO_ON_FAILURE = "onFailure"; //$NON-NLS-1$
    private static final String INFO_LOG_LEVEL = "logLevel"; //$NON-NLS-1$
    private static final String INFO_PROCEDURES = "procedures"; //$NON-NLS-1$
    private static final String INFO_PRODUCT_LIBRARY = "productLibrary"; //$NON-NLS-1$
    private static final String INFO_PLUGIN_VERSION = "pluginVersion"; //$NON-NLS-1$
    private static final String INFO_TIME = "time"; //$NON-NLS-1$

    private UserSpace userSpace = null;

    /**
     * Parameters of the current call of the remote test suite driver program,
     * saved with the result user space. Set by
     * {@link #getParameterList(I5ServiceProgram, List, String[])} from the same
     * values as the parameters.
     */
    private Map<String, String> runInformation = null;

    /**
     * Constructor of the test suite driver program.
     * 
     * @param aConnection Connection to the i5.
     */
    public RPGUnitTestRunner(IBMiConnection aConnection) {
        super(new I5Object(PROGRAM, TYPE, new I5Library(Preferences.getInstance().getProductLibrary(), aConnection)));
        userSpace = null;
    }

    /**
     * Produces the parameter list of the remote driver program. Sets
     * {@link #runInformation} from the same values.
     *
     * @param aServiceProgram Name of the service program (test suite).
     * @param aListOfProcedure Names of the procedures (test cases) or
     *        <code>null</code> for all test cases.
     * @param aLibraryList Library list for executing the unit test.
     * @return Parameter list of the remote test suite driver program.
     * @throws Exception
     */
    private ProgramParameter[] getParameterList(I5ServiceProgram aServiceProgram, List<String> aListOfProcedure, String[] aLibraryList)
        throws Exception {

        Preferences tPreferences = Preferences.getInstance();
        RucalltstCommand tCommand = new RucalltstCommand();

        QSYSObjectPathName usPath = new QSYSObjectPathName(userSpace.getPath());

        ProgramParameter[] parameter = new ProgramParameter[PARM_NUM_ENTRIES];

        // Parameter 1: Return Code
        parameter[PARM_RETURN_CODE] = new ProgramParameter(ProgramParameter.PASS_BY_REFERENCE, 4);

        // Parameter 2: User space name
        parameter[PARM_USER_SPACE] = produceStringParameter(usPath.toQualifiedObjectName(), 20);

        // Parameter 3: Service program name
        parameter[PARM_SERVICE_PROGRAM] = produceStringParameter(aServiceProgram.getPathName().toQualifiedObjectName(), 20);
        tCommand.add("TSTPGM", aServiceProgram.getLibrary().getName() + "/" + aServiceProgram.getName()); //$NON-NLS-1$ //$NON-NLS-2$

        // Parameter 4: Optional. Procedure name
        String tProcedures;
        if (aListOfProcedure != null && aListOfProcedure.size() > 0) {
            parameter[PARM_PROCEDURE_NAME] = produceVarlenStringArrayParameter(aListOfProcedure, PROCNMS_T_NAME_LENGTH);
            tCommand.addQuotedList("TSTPRC", aListOfProcedure); //$NON-NLS-1$
            tProcedures = String.join(" ", aListOfProcedure); //$NON-NLS-1$
        } else {
            // parameter[PARM_PROCEDURE_NAME] = produceNullParameter();
            ArrayList<String> tListOfProcedure = new ArrayList<>();
            tListOfProcedure.add(TSTPRC_ALL);
            parameter[PARM_PROCEDURE_NAME] = produceVarlenStringArrayParameter(tListOfProcedure, PROCNMS_T_NAME_LENGTH);
            tCommand.add("TSTPRC", TSTPRC_ALL); //$NON-NLS-1$
            tProcedures = TSTPRC_ALL;
        }

        // Parameter 5: Order
        String tOrder = tPreferences.getRunOrder();
        parameter[PARM_ORDER] = produceStringParameter(tOrder, 10);
        tCommand.add("ORDER", tOrder); //$NON-NLS-1$

        // Parameter 6: Detail
        String tDetail = tPreferences.getDetail();
        parameter[PARM_DETAIL] = produceStringParameter(tDetail, 10);
        tCommand.add("DETAIL", tDetail); //$NON-NLS-1$

        // Parameter 7: Output
        String tOutput;
        if (tPreferences.isReportDisabled()) {
            tOutput = Preferences.OUTPUT_NONE;
        } else {
            tOutput = tPreferences.getOutput();
        }
        parameter[PARM_OUTPUT] = produceStringParameter(tOutput, 10);
        tCommand.add("OUTPUT", tOutput); //$NON-NLS-1$

        // Parameter 8: Library list
        parameter[PARM_LIBRARY_LIST] = produceStringArrayParameter(aLibraryList, 10);
        tCommand.addList("LIBL", aLibraryList); //$NON-NLS-1$

        // Parameter 9: Qualified job description name
        I5ObjectName tJobDescription = tPreferences.getJobDescription();
        parameter[PARM_JOB_DESCRIPTION] = producesQualifiedObjectName(tJobDescription);
        if (new I5LibraryList(aLibraryList).isTypeOf(I5LibraryList.TYPE_JOBD)) {
            tCommand.add("JOBD", getQualifiedName(tJobDescription)); //$NON-NLS-1$
        }

        // Parameter 10: Reclaim resources
        String tReclaimResources = tPreferences.getReclaimResources();
        parameter[PARM_RECLAIM_RESOURCES] = produceStringParameter(tReclaimResources, 10);
        tCommand.add("RCLRSC", tReclaimResources); //$NON-NLS-1$

        // Parameter 11: XML stream file
        String tXmlStmf;
        if (tPreferences.isXmlStmfDisabled()) {
            tXmlStmf = Preferences.XML_STMF_NONE;
        } else {
            tXmlStmf = tPreferences.getXmlStmf();
        }
        parameter[PARM_XML_STMF] = produceStringParameter(tXmlStmf, 1024);
        if (StringHelper.isNullOrEmpty(tXmlStmf)) {
            tCommand.add("XMLSTMF", XMLSTMF_NONE); //$NON-NLS-1$
        } else {
            tCommand.addQuoted("XMLSTMF", tXmlStmf); //$NON-NLS-1$
        }

        // Parameter 12: XML type
        String tXmlType = tPreferences.getXmlType();
        parameter[PARM_XML_TYPE] = produceStringParameter(tXmlType, 10);
        tCommand.add("XMLTYPE", tXmlType); //$NON-NLS-1$

        // Parameter 13: Assert Mode
        String tAssertMode = tPreferences.getAssertMode();
        parameter[PARM_ASSERT_MODE] = produceStringParameter(tAssertMode, 10);
        tCommand.add("ONFAILURE", tAssertMode); //$NON-NLS-1$

        // Parameter 14: Log level
        String tLogLevel = tPreferences.getLogLevel();
        parameter[PARM_LOG_LEVEL] = produceStringParameter(tLogLevel, 10);
        tCommand.add("LOGLEVEL", tLogLevel); //$NON-NLS-1$

        runInformation = new LinkedHashMap<>();
        runInformation.put(INFO_COMMAND, tCommand.toString());
        runInformation.put(INFO_ON_FAILURE, tAssertMode);
        runInformation.put(INFO_LOG_LEVEL, tLogLevel);
        runInformation.put(INFO_PROCEDURES, tProcedures);

        return parameter;
    }

    /**
     * Returns the name of a job description as parameter JOBD of command
     * RUCALLTST expects it.
     *
     * @param aJobDescription job description
     * @return <code>*DFT</code>, <code>name</code> or <code>library/name</code>
     */
    private String getQualifiedName(I5ObjectName aJobDescription) {
        if (Preferences.JOBD_NAME_DFT.equalsIgnoreCase(aJobDescription.getName()) || StringHelper.isNullOrEmpty(aJobDescription.getLibrary())) {
            return aJobDescription.getName();
        }
        return aJobDescription.getLibrary() + "/" + aJobDescription.getName(); //$NON-NLS-1$
    }

    /**
     * Retrieves the return code from the parameter list of the remote test
     * suite driver program.
     * 
     * @param aProgram Remote test site driver program.
     * @return Return code that indicates the final status of the test suite.
     */
    private int getReturnCode(ProgramCall aProgram) {
        AS400Bin4 intConv = new AS400Bin4();
        int tReturnCode = intConv.toInt(aProgram.getParameterList()[PARM_RETURN_CODE].getOutputData());
        return tReturnCode;
    }

    @Override
    protected UnitTestSuite retrieveUnitTestResult(I5ServiceProgram aServiceprogram, List<String> aListOfProcedure) throws Exception {

        if (testResult != null) {
            return testResult;
        }

        // Get total size of user space
        byte[] bytes = new byte[4];
        userSpace.read(bytes, 0);

        int tTotalSizeUserSpace = new AS400Bin4().toInt(bytes);

        bytes = new byte[tTotalSizeUserSpace];
        userSpace.read(bytes, 0);

        saveUserSpace(bytes, aServiceprogram);

        UnitTestResultParser parser = new UnitTestResultParser(getCharConverter(), getConnection().getConnectionName());
        testResult = parser.parse(bytes, aServiceprogram);

        return testResult;
    }

    /**
     * Saves the result user space into the folder named by the system property
     * {@value UserSpaceFile#DUMP_USER_SPACE_DIR}, before it is parsed, so that
     * also a result is kept, that the parser cannot read. Replaces the files of
     * the last run of the test suite. Errors are logged and do not stop the
     * test run.
     *
     * @param aBytes used part of the user space
     * @param aServiceProgram test suite the result belongs to
     */
    private void saveUserSpace(byte[] aBytes, I5ServiceProgram aServiceProgram) {

        File tFolder = UserSpaceFile.getDumpUserSpaceDir();
        if (tFolder == null) {
            return;
        }

        String tLibrary = aServiceProgram.getLibrary().getName();
        try {
            Map<String, String> tInformation = new LinkedHashMap<>(runInformation);
            tInformation.put(INFO_PRODUCT_LIBRARY, getLibrary().getName());
            tInformation.put(INFO_PLUGIN_VERSION, RPGUnitCorePlugin.getDefault().getVersion());
            tInformation.put(INFO_TIME, OffsetDateTime.now().truncatedTo(ChronoUnit.SECONDS).format(DateTimeFormatter.ISO_OFFSET_DATE_TIME));
            UserSpaceFile.of(aServiceProgram.getName(), aBytes, getSystem().getCcsid(), tLibrary).write(tFolder, tInformation);
        } catch (Exception e) {
            RPGUnitCorePlugin.logError("Could not save the result user space of test suite " + tLibrary + "/" + aServiceProgram.getName() //$NON-NLS-1$ //$NON-NLS-2$
                + " in folder " + tFolder.getPath() + ".", e); //$NON-NLS-1$ //$NON-NLS-2$
        }
    }

    private UserSpace createUserspace() {
        String tSeconds = String.valueOf(System.currentTimeMillis() / 1000);
        String usName = USERSPACE_PREFIX + tSeconds.substring(tSeconds.length() - 8);
        UserSpace us = null;

        try {
            us = new UserSpace(getSystem(), QSYSObjectPathName.toPath(USERSPACE_LIBRARY, usName, USERSPACE_OBJ_TYPE));
            us.setMustUseProgramCall(true);
            us.create(USERSPACE_INITIAL_SIZE, true, USERSPACE_EXT_ATTRIBUTE, (byte)0x00, USERSPACE_DESCRIPTION, USERSPACE_AUTHORITY);
        } catch (Exception e) {
            RPGUnitCorePlugin.logError("Error during userspace creation for unit test execution.", e); //$NON-NLS-1$
            return us;
        }

        // Older libraries do not extend the user space themselves.
        try {
            us.setAutoExtendible(true);
        } catch (Exception e) {
            RPGUnitCorePlugin.logError("Could not make the userspace for unit test execution automatically extendible.", e); //$NON-NLS-1$
        }

        return us;
    }

    @Override
    protected void prepareTest(I5ServiceProgram aUnitTestServiceprogram, List<String> aListOfProcedure) throws UnitTestException {

        if (aUnitTestServiceprogram.getExecutionLibraryList().isTypeOf(I5LibraryList.TYPE_JOBD)) {

            I5ObjectName tJobDescription = getJobDescription(aUnitTestServiceprogram);
            if (!isJobDescriptionAvailable(tJobDescription)) {
                throw new UnitTestException(
                    Messages.bind(Messages.Can_not_execute_unit_test_A_B_due_to_missing_job_description_C,
                        new Object[] { aUnitTestServiceprogram.getLibrary(), aUnitTestServiceprogram.getName(), tJobDescription.toString() }),
                    UnitTestException.Type.unexpectedError);
            }
        }

        userSpace = createUserspace();
    }

    private boolean isJobDescriptionAvailable(I5ObjectName tJobDescription) {
        if (!isLibraryAvailable(tJobDescription.getLibrary())) {
            return false;
        }
        boolean tAvailable = false;
        try {
            ObjectList objects = new ObjectList(getSystem(), tJobDescription.getLibrary(), tJobDescription.getName(), "*JOBD"); //$NON-NLS-1$
            objects.load();
            tAvailable = objects.getObjects().hasMoreElements();
        } catch (Exception e) {
            RPGUnitCorePlugin.logError("Error during check for unit test case runner.", e); //$NON-NLS-1$
        }
        return tAvailable;
    }

    private boolean isLibraryAvailable(String library) {
        boolean tAvailable = false;
        try {
            ObjectList objects = new ObjectList(getSystem(), "QSYS", library, "*LIB"); //$NON-NLS-1$ //$NON-NLS-2$
            objects.load();
            tAvailable = objects.getObjects().hasMoreElements();
        } catch (Exception e) {
            RPGUnitCorePlugin.logError("Error during check for unit test case runner.", e); //$NON-NLS-1$
        }
        return tAvailable;
    }

    private I5ObjectName getJobDescription(I5ServiceProgram aUnitTestServiceprogram) {
        I5ObjectName tJobDescription = Preferences.getInstance().getJobDescription();
        if (Preferences.getInstance().useDefaultJobDescriptionForLibraryList()) {
            tJobDescription = getDefaultJobDescription(aUnitTestServiceprogram);
        }
        return tJobDescription;
    }

    private I5ObjectName getDefaultJobDescription(I5ServiceProgram aUnitTestServiceprogram) {
        return new I5ObjectName("RPGUNIT", aUnitTestServiceprogram.getLibrary().getName()); //$NON-NLS-1$
    }

    @Override
    protected int executeTest(I5ServiceProgram aServiceProgram, List<String> aListOfProcedure, String[] aLibraryList) throws Exception {

        testResult = null;

        int returnCode = 0;

        ProgramCall program = new ProgramCall(getSystem());
        program.setProgram(getPath());
        program.setParameterList(getParameterList(aServiceProgram, aListOfProcedure, aLibraryList));

        String captureJobLog = Preferences.getInstance().getCaptureJobLog();
        byte[] startingMessageKey = new byte[] { 0x00, 0x00, 0x00, 0x00 };
        if (!Preferences.DEBUG_CAPTURE_JOBLOG_OFF.equals(captureJobLog)) {
            QueuedMessage[] jobLogMessages = getNewestJobLogEntry(program.getServerJob());
            if (jobLogMessages.length > 0) {
                startingMessageKey = jobLogMessages[0].getKey();
            }
        }

        if (program.run()) {
            returnCode = getReturnCode(program);
        } else {

            AS400Message[] msgList = program.getMessageList();
            StringBuilder as400ErrorMsg = new StringBuilder();
            for (int j = 0; j < msgList.length; j++) {
                as400ErrorMsg.append(msgList[j].getID() + " - " + msgList[j].getText()); //$NON-NLS-1$
                String messageHelp = msgList[j].getHelp();
                if (!StringHelper.isNullOrEmpty(messageHelp)) {
                    as400ErrorMsg.append(" "); //$NON-NLS-1$
                    as400ErrorMsg.append(messageHelp);
                }
            }
            RPGUnitCorePlugin.logError(as400ErrorMsg.toString());
            captureJobLog(program, aServiceProgram, startingMessageKey);
            throw new UnitTestException(
                Messages.bind(Messages.Unit_test_A_B_ended_unexpected_with_error_message, new Object[] { aServiceProgram.getLibrary(),
                    aServiceProgram.getName(), as400ErrorMsg.toString(), program.getServerJob().toString() }),
                UnitTestException.Type.unexpectedError);
        }

        if (Preferences.DEBUG_CAPTURE_JOBLOG_ALL.equals(captureJobLog)) {
            captureJobLog(program, aServiceProgram, startingMessageKey);
        } else if (Preferences.DEBUG_CAPTURE_JOBLOG_ERRORS_ON_ERROR.equals(captureJobLog)
            || Preferences.DEBUG_CAPTURE_JOBLOG_ALL_ON_ERROR.equals(captureJobLog)) {
            retrieveUnitTestResult(aServiceProgram, aListOfProcedure);
            if (testResult.isError()) {
                captureJobLog(program, aServiceProgram, startingMessageKey);
            }
        }

        return returnCode;
    }

    private void captureJobLog(ProgramCall program, I5ServiceProgram aServiceProgram, byte[] startingMessageKey) throws Exception {

        SimpleDateFormat formatter = new SimpleDateFormat("yyyy-MM-dd, HH:mm:ss"); //$NON-NLS-1$

        String now = formatter.format(new Date());
        String newJobLogEntry = Messages.bind(Messages.A_Result_of_iRPGUnit_Test_Case_B_served_by_server_job_C,
            new Object[] { now, aServiceProgram, program.getServerJob() });
        logMessage(newJobLogEntry);

        QueuedMessage[] jobLogMessages = getJobLog(program.getServerJob(), startingMessageKey, -1);

        boolean formatted = Preferences.getInstance().isFormattedJobLog();

        for (QueuedMessage jobLogMessage : jobLogMessages) {

            // Skip starting message key, because it was the last message in
            // the queue, before running the unit test
            if (java.util.Arrays.equals(startingMessageKey, jobLogMessage.getKey())) {
                continue;
            }

            if (Preferences.DEBUG_CAPTURE_JOBLOG_ERRORS_ON_ERROR.equals(Preferences.getInstance().getCaptureJobLog())) {
                if (!isError(jobLogMessage)) {
                    continue;
                }
            }

            if (formatted) {
                jobLogMessage.load(MessageFile.SUBSTITUTE_FORMATTING_CHARACTERS);
            } else {
                jobLogMessage.load(MessageFile.NO_FORMATTING);
            }

            newJobLogEntry = jobLogMessage.getID() + " (" + getMessageType(jobLogMessage) + "): " + jobLogMessage.getText(); //$NON-NLS-1$ //$NON-NLS-2$

            String messageHelp = jobLogMessage.getMessageHelpReplacement();
            if (!StringHelper.isNullOrEmpty(messageHelp)) {
                newJobLogEntry += NEW_LINE + messageHelp;
            }

            newJobLogEntry += NEW_LINE + createProgramEntry(formatted, Messages.Sending, jobLogMessage.getFromProgram(),
                jobLogMessage.getSendingModuleName(), jobLogMessage.getSendingProcedureName(), jobLogMessage.getSendingStatementNumbers());

            newJobLogEntry += NEW_LINE + createProgramEntry(formatted, Messages.Receiving, jobLogMessage.getReceivingProgramName(),
                jobLogMessage.getReceivingModuleName(), jobLogMessage.getReceivingProcedureName(), jobLogMessage.getReceiverStatementNumbers());

            logMessage(newJobLogEntry);
        }
    }

    private boolean isError(QueuedMessage message) {

        int type = message.getType();

        if (type == QueuedMessage.ESCAPE || type == QueuedMessage.ESCAPE_NOT_HANDLED) {
            return true;
        }

        return false;
    }

    private String getMessageType(QueuedMessage message) {
        return QueuedMessageHelper.getMessageType(message);
    }

    private QueuedMessage[] getNewestJobLogEntry(Job serverJob) throws Exception {
        return getJobLog(serverJob, MessageQueue.NEWEST, 1);
    }

    private QueuedMessage[] getJobLog(Job serverJob, byte[] startingMessageKey, int count) throws Exception {

        AS400 system = serverJob.getSystem();
        String job = serverJob.getName();
        String user = serverJob.getUser();
        String number = serverJob.getNumber();

        JobLog jobLog = null;

        try {

            jobLog = new JobLog(system, job, user, number);
            jobLog.setListDirection(true);
            jobLog.clearAttributesToRetrieve();
            jobLog.addAttributeToRetrieve(JobLog.REPLACEMENT_DATA);
            jobLog.addAttributeToRetrieve(JobLog.MESSAGE_WITH_REPLACEMENT_DATA);
            jobLog.addAttributeToRetrieve(JobLog.MESSAGE_HELP_WITH_REPLACEMENT_DATA);
            jobLog.addAttributeToRetrieve(JobLog.SENDING_PROGRAM_NAME);
            jobLog.addAttributeToRetrieve(JobLog.SENDING_MODULE_NAME);
            jobLog.addAttributeToRetrieve(JobLog.SENDING_PROCEDURE_NAME);
            jobLog.addAttributeToRetrieve(JobLog.SENDING_STATEMENT_NUMBERS);
            jobLog.addAttributeToRetrieve(JobLog.RECEIVING_PROGRAM_NAME);
            jobLog.addAttributeToRetrieve(JobLog.RECEIVING_MODULE_NAME);
            jobLog.addAttributeToRetrieve(JobLog.RECEIVING_PROCEDURE_NAME);
            jobLog.addAttributeToRetrieve(JobLog.RECEIVING_STATEMENT_NUMBERS);
            jobLog.setStartingMessageKey(startingMessageKey);
            jobLog.load();

            QueuedMessage[] messages;

            if (count <= 0) {
                messages = jobLog.getMessages(-1, -1);
            } else {
                if (count > jobLog.getLength()) {
                    count = jobLog.getLength();
                }
                messages = jobLog.getMessages(jobLog.getLength() - count, count);
            }

            return messages;

        } catch (Throwable e) {
            e.printStackTrace();

        } finally {
            if (jobLog != null) {
                jobLog.close();
            }
        }

        return new QueuedMessage[0];
    }

    private String createProgramEntry(boolean formatted, String label, String programName, String moduleName, String procedureName,
        String[] statementNumbers) {

        // Show first available statement number
        String statement = null;
        for (int i = 0; i < statementNumbers.length; i++) {
            if (!StringHelper.isNullOrEmpty(statementNumbers[i])) {
                statement = statementNumbers[i];
                break;
            }
        }

        String message;
        if (formatted) {
            label = "   " + label;
            message = Messages.bind(Messages.A_program_B_module_C_procedure_D_statement_E_FORMATTED,
                new Object[] { label, getValueOrNull(programName), label, getValueOrNull(moduleName), label, getValueOrNull(procedureName), label,
                    getValueOrNull(statement) });
        } else {
            message = Messages.bind(Messages.A_program_B_module_C_procedure_D_statement_E_UNFORMATTED,
                new Object[] { label, getValueOrNull(programName), label, getValueOrNull(moduleName), label, getValueOrNull(procedureName), label,
                    getValueOrNull(statement) });
        }

        return message.toString();
    }

    private String getValueOrNull(String value) {

        if (StringHelper.isNullOrEmpty(value)) {
            return QueuedMessageHelper.IBM_NULL;
        }

        return value.trim();
    }

    private void logMessage(String message) {

        if (StringHelper.isNullOrEmpty(message)) {
            return;
        }

        QSYSCommandSubSystem commandSubSystem = getConnection().getCommandSubSystem();
        commandSubSystem.logExplanation(message);
    }

    @Override
    protected void cleanUpTest(I5ServiceProgram tServiceProgramName, List<String> aProcedure) {
        try {
            if (userSpace != null) {
                userSpace.delete();
            }
        } catch (Exception e) {
            // ignore exceptions
        }
    }
}
