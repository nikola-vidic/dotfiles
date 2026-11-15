local opts = { noremap = true, silent = true }

local mappings = {
    { { "n", "v" }, "<leader>e",   "workbench.view.explorer" },
    { { "n", "v" }, "<leader>m",   "workbench.action.toggleSidebarVisibility" },
    { { "n", "v" }, "<leader>o",   "workbench.action.openRecent" },
    { { "n", "v" }, "<leader>q",   "workbench.action.quickTextSearch" },
    { { "n" },      "<leader>ff",  "actions.find" },
    { { "n" },      "<leader>fr",  "references-view.findReferences" },
    { { "n" },      "<leader>r",   "editor.action.rename" },
    -- debug
    { { "n" },      "<leader>k",   "editor.debug.action.toggleBreakpoint" },
    { { "n" },      "<leader>db",  "workbench.action.debug.start" },
    { { "n" },      "<leader>dc",  "workbench.action.debug.continue" },
    { { "n" },      "<leader>do",  "workbench.action.debug.stepOver" },
    { { "n" },      "<leader>di",  "workbench.action.debug.stepInto" },
    { { "n" },      "<leader>du",  "workbench.action.debug.stepOut" },
    { { "n" },      "<leader>dq",  "workbench.action.debug.stop" },
    { { "n" },      "<leader>dr",  "editor.debug.action.runToCursor" },
    -- goto definition
    { { "n" },      "gl",          "editor.action.revealDefinitionAside" },
    { { "n" },      "gd",          "editor.action.revealDefinition" },
    { { "n" },      "gi",          "editor.action.peekImplementation" },
    { { "n" },      "gt",          "editor.action.peekTypeDefinition" },
    -- build
    { { "n" },      "<leader>b",   "workbench.action.tasks.build" },
    -- copy path
    { { "n" },      "<leader>yp",  "workbench.action.files.copyPathOfActiveFile" },
    { { "n" },      "<leader>yr",  "copyRelativeFilePath" },
    -- next
    { { "n" },      "]d",          "editor.action.marker.nextInFiles" },
    { { "n" },      "[d",          "editor.action.marker.prevInFiles" },
    { { "n" },      "]c",          "editor.action.dirtydiff.next" },
    { { "n" },      "[c",          "editor.action.dirtydiff.previous" },
    { { "n" },      "]e",          "workbench.action.compareEditor.nextChange" },
    { { "n" },      "[e",          "workbench.action.compareEditor.previousChange" },
    { { "n", "v" }, "]f",          "search.action.focusNextSearchResult" },
    { { "n", "v" }, "[f",          "search.action.focusPreviousSearchResult" },
    { { "n" },      "<Tab>",       "workbench.action.nextEditorInGroup" },
    { { "n" },      "<S-Tab>",     "workbench.action.previousEditorInGroup" },
    -- gitlab
    { { "n" },      "<leader>g",   "currentBranchInfo.focus" },
    -- testing
    { { "n" },      "<leader>x",   "workbench.action.tasks.test" },
    { { "n" },      "<leader>tr",  "testing.refreshTests" },
    { { "n" },      "<leader>tca", "testing.coverageAll" },
    { { "n" },      "<leader>tt",  "testing.runAtCursor" },
    { { "n" },      "<leader>ta",  "testing.runAll" },
    { { "n" },      "<leader>tf",  "testing.runCurrentFile" },
    { { "n" },      "<leader>td",  "testing.debugAtCursor" },
    { { "n" },      "<leader>to",  "testing.showMostRecentOutput" },
    { { "n" },      "<leader>ti",  "testing.toggleInlineTestOutput" },
    -- symbols
    { { "n" },      "<leader>sa",  "workbench.action.showAllSymbols" },
    -- pwsh
    { { "v" },      "<leader>p",   "PowerShell.RunSelection" },
    -- git
    { { "n" },      "<leader>a",   "git.diff.stageHunk" },
    { { "v" },      "<leader>a",   "git.stageSelectedRanges" },
    { { "v" },      "<leader>u",   "git.unstageSelectedRanges" },
    { { "n" },      "<leader>fa",  "git.stageFile" },
    { { "n" },      "<leader>fu",  "git.unstageFile" },
    { { "n" },      "<leader>df",  "git.openChange" },
    -- diff
    { { "n" },      "<leader>dr",  "diffEditor.revert" },
    --
    { { "n" },      "<leader>sr",  "editor.action.startFindReplaceAction" },
}

for _, mapping in ipairs(mappings) do
    local mode, key, command = mapping[1], mapping[2], mapping[3]
    vim.keymap.set(mode, key, function()
        vim.fn.VSCodeNotify(command)
    end, opts)
end

vim.api.nvim_create_user_command("Grep", function(opts)
    require("vscode").action("search.action.openNewEditor", {
        args = {
            query = opts.args,
            triggerSearch = true,
            focusResults = true,
            isRegexp = false,
            contextLines = 0,
        },
    })
end, { nargs = "+" })

vim.keymap.set({ "n" }, "<leader>sw", function()
    require("vscode").action("search.action.openNewEditor", {
        args = {
            query = vim.fn.expand("<cword>"),
            triggerSearch = true,
            focusResults = true,
            isRegexp = false,
            contextLines = 2,
        },
    })
end, opts)

vim.api.nvim_create_user_command("Todo", function()
    require("vscode").action("search.action.openNewEditor", {
        args = {
            query = [[\b(TODO|FIXME|BUG|HACK):]],
            triggerSearch = true,
            focusResults = true,
            isRegexp = true,
            contextLines = 1,
        },
    })
end, { desc = "Search workspace for TODO/FIXME/HACK markers" })

vim.api.nvim_create_user_command("Eval", function()
    vim.fn.VSCodeNotify("editor.debug.action.selectionToRepl")
end, { desc = "Evaluate selection or current line in the Debug Console" })

local function open_path_in_vscode(path)
    require("vscode").eval_async([[
        const editor = vscode.window.activeTextEditor;
        if (!editor) throw new Error("No active editor");
        if (!args) throw new Error("No path provided");

        const path = args.replace(/\\+/g, "/");
        const current = editor.document.uri;

        let target;

        if (/^[A-Za-z]:\//.test(path)) {
            target = current.with({ path: "/" + path });
        } else if (path.startsWith("/")) {
            target = current.with({ path });
        } else {
            target = vscode.Uri.joinPath(current, "..", path);
        }

        const stat = await vscode.workspace.fs.stat(target);

        if (stat.type & vscode.FileType.Directory) {
            await vscode.commands.executeCommand(
                "vscode.openFolder",
                target,
                { forceNewWindow: true }
            );
        } else {
            const document =
                await vscode.workspace.openTextDocument(target);

            await vscode.window.showTextDocument(document);
        }
    ]], { args = path })
end

vim.keymap.set("n", "gf", function()
    local original = vim.o.isfname
    vim.opt.isfname:remove("=")
    vim.opt.isfname:append({ "58", "92" }) -- Colon and backslash
    local name = vim.fn.expand("<cfile>")
    vim.o.isfname = original

    open_path_in_vscode(name)
end, { desc = "Open file or directory under cursor" })

vim.keymap.set("n", "gb", function()
    local line = vim.api.nvim_get_current_line()
    local column = vim.api.nvim_win_get_cursor(0)[2]

    local original = vim.o.isfname
    vim.opt.isfname:remove("=")
    vim.opt.isfname:append({ "58", "92" })

    local offset, name, position = 0, 0, 0
    while true do
        local match = vim.fn.matchstrpos(line, [[\f\+]], offset)
        if match[2] < 0 then break end

        if column >= match[2] and column < match[3] then
            name = match[1]
            position = column - match[2] + 1
            break
        end

        offset = match[3]
    end

    vim.o.isfname = original

    if not name then
        vim.notify("No path under cursor", vim.log.levels.ERROR)
        return
    end

    -- Include the next separator to preserve directory and drive roots.
    local separator = name:find("[/\\]", position)
    local path = separator and name:sub(1, separator) or name

    open_path_in_vscode(path)
end, { desc = "Browse path through cursor component" })
