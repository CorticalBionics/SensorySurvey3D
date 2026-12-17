function condensedTable = condense_test_logs(tl_table)
%CONDENSE_TEST_LOGS Group test-log rows into condensed set/comment strings.
%
%   condensedTable = condense_test_logs(tl_table) condenses a test-log table
%   so each row contains compressed set values and a summarized comment for
%   one unique combination of participant, session, executive, and paradigm.

    arguments
        tl_table table
    end

    requiredVars = ["participant", "session", "set", "executive", "paradigm", "comment"];
    missingVars = setdiff(requiredVars, string(tl_table.Properties.VariableNames));
    if ~isempty(missingVars)
        error("condense_test_logs:MissingVariable", ...
            "Input table is missing variable(s): %s", strjoin(missingVars, ", "));
    end

    groupVars = ["participant", "session", "executive", "paradigm"];

    if isempty(tl_table)
        condensedTable = tl_table(:, groupVars);
        condensedTable.sets = strings(0, 1);
        condensedTable.Comments = strings(0, 1);
        condensedTable = condensedTable(:, ["participant", "session", "sets", ...
            "Comments", "executive", "paradigm"]);
        return
    end

    [groupID, groupedKeys] = findgroups(tl_table(:, groupVars));
    groupedSets = splitapply(@compressSetList, tl_table.set, groupID);
    groupedComments = splitapply(@compressCommentList, tl_table.comment, groupID);

    condensedTable = groupedKeys;
    condensedTable.sets = groupedSets;
    condensedTable.Comments = groupedComments;
    condensedTable = condensedTable(:, ["participant", "session", "sets", ...
        "Comments", "executive", "paradigm"]);
    condensedTable = sortrows(condensedTable, groupVars);
end

function setStr = compressSetList(setValues)
    setValues = unique(setValues(:).');
    setStr = compressIntegerRuns(setValues);
end

function commentStr = compressCommentList(commentValues)
    comments = string(commentValues(:));
    comments(ismissing(comments)) = "";

    electrodeValues = cell(numel(comments), 1);
    allElectrodeComments = true;

    for i = 1:numel(comments)
        tok = regexp(comments(i), '^Electrodes?\s*\[([^\]]+)\]:', ...
            'tokens', 'once', 'ignorecase');
        if isempty(tok)
            allElectrodeComments = false;
            break
        end

        values = regexp(tok{1}, '-?\d+', 'match');
        if isempty(values)
            allElectrodeComments = false;
            break
        end

        electrodeValues{i} = str2double(values);
    end

    if allElectrodeComments
        allValues = unique([electrodeValues{:}]);
        rangeText = compressIntegerRuns(allValues);

        if isempty(allValues)
            commentStr = "<multiple unique comments>.";
        elseif numel(allValues) == 1
            commentStr = "Electrode [" + rangeText + "]";
        else
            commentStr = "Electrodes [" + rangeText + "]";
        end
        return
    end

    if all(comments == comments(1))
        commentStr = comments(1);
    else
        commentStr = "<multiple unique comments>.";
    end
end

function rangeStr = compressIntegerRuns(values)
    values = unique(values(:).');
    if isempty(values)
        rangeStr = "";
        return
    end

    runBreaks = [1, find(diff(values) ~= 1) + 1, numel(values) + 1];
    parts = strings(1, numel(runBreaks) - 1);

    for k = 1:numel(parts)
        idx1 = runBreaks(k);
        idx2 = runBreaks(k + 1) - 1;

        if idx1 == idx2
            parts(k) = string(values(idx1));
        else
            parts(k) = string(values(idx1)) + ":" + string(values(idx2));
        end
    end

    rangeStr = strjoin(parts, ",");
end
