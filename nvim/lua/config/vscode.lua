local vscode = require("vscode")
local opts = { noremap = true, silent = true }

local mappings = {
    { { "n", "v" }, "<leader>e",   "workbench.view.explorer" },
    { { "n", "v" }, "<leader>m",   "workbench.action.toggleSidebarVisibility" },
    { { "n", "v" }, "<leader>o",   "workbench.action.openRecent" },
    { { "n", "v" }, "<leader>q",   "workbench.action.quickTextSearch" },
    { "n",          "<leader>ff",  "actions.find" },
    { "n",          "<leader>fr",  "references-view.findReferences" },
    { "n",          "<leader>r",   "editor.action.rename" },
    { "n",          "<leader>k",   "editor.debug.action.toggleBreakpoint" },
    { "n",          "<leader>db",  "workbench.action.debug.start" },
    { "n",          "<leader>dc",  "workbench.action.debug.continue" },
    { "n",          "<leader>do",  "workbench.action.debug.stepOver" },
    { "n",          "<leader>di",  "workbench.action.debug.stepInto" },
    { "n",          "<leader>du",  "workbench.action.debug.stepOut" },
    { "n",          "<leader>dq",  "workbench.action.debug.stop" },
    { "n",          "<leader>dr",  "workbench.action.debug.runToCursor" },
    { "n",          "gl",          "editor.action.revealDefinitionAside" },
    { "n",          "gd",          "editor.action.revealDefinition" },
    { "n",          "gi",          "editor.action.peekImplementation" },
    { "n",          "gt",          "editor.action.peekTypeDefinition" },
    { "n",          "<leader>b",   "workbench.action.tasks.build" },
    { "n",          "<leader>yp",  "workbench.action.files.copyPathOfActiveFile" },
    { "n",          "<leader>yr",  "copyRelativeFilePath" },
    { "n",          "]d",          "editor.action.marker.nextInFiles" },
    { "n",          "[d",          "editor.action.marker.prevInFiles" },
    { "n",          "]c",          "editor.action.dirtydiff.next" },
    { "n",          "[c",          "editor.action.dirtydiff.previous" },
    { "n",          "]e",          "workbench.action.compareEditor.nextChange" },
    { "n",          "[e",          "workbench.action.compareEditor.previousChange" },
    { { "n", "v" }, "]f",          "search.action.focusNextSearchResult" },
    { { "n", "v" }, "[f",          "search.action.focusPreviousSearchResult" },
    { "n",          "<Tab>",       "workbench.action.nextEditorInGroup" },
    { "n",          "<S-Tab>",     "workbench.action.previousEditorInGroup" },
    { "n",          "<leader>g",   "currentBranchInfo.focus" },
    { "n",          "<leader>x",   "workbench.action.tasks.test" },
    { "n",          "<leader>tr",  "testing.refreshTests" },
    { "n",          "<leader>tca", "testing.coverageAll" },
    { "n",          "<leader>tt",  "testing.runAtCursor" },
    { "n",          "<leader>ta",  "testing.runAll" },
    { "n",          "<leader>tf",  "testing.runCurrentFile" },
    { "n",          "<leader>td",  "testing.debugAtCursor" },
    { "n",          "<leader>to",  "testing.showMostRecentOutput" },
    { "n",          "<leader>ti",  "testing.toggleInlineTestOutput" },
    { "n",          "<leader>sa",  "workbench.action.showAllSymbols" },
    { { "n", "v" }, "<leader>p",   "PowerShell.RunSelection" },
    { "n",          "<leader>a",   "git.diff.stageHunk" },
    { "v",          "<leader>a",   "git.stageSelectedRanges" },
    { "v",          "<leader>u",   "git.unstageSelectedRanges" },
    { "n",          "<leader>fa",  "git.stageFile" },
    { "n",          "<leader>fu",  "git.unstageFile" },
    { "n",          "<leader>df",  "git.openChange" },
    { "n",          "<leader>dr",  "diffEditor.revert" },
    { "n",          "<leader>sr",  "editor.action.startFindReplaceAction" },
}

for _, mapping in ipairs(mappings) do
    local mode, key, command = unpack(mapping)
    vim.keymap.set(mode, key, function()
        vscode.action(command)
    end, opts)
end

local function search_editor(query, regex, context)
    vscode.action("search.action.openNewEditor", {
        args = {
            query = query,
            isRegexp = regex,
            contextLines = context,
            triggerSearch = true,
            focusResults = true,
        },
    })
end

vim.api.nvim_create_user_command("Grep", function(command)
    search_editor(command.args, false, 0)
end, { nargs = "+" })

vim.keymap.set("n", "<leader>sw", function()
    search_editor(vim.fn.expand("<cword>"), false, 2)
end, opts)

vim.api.nvim_create_user_command("Todo", function()
    search_editor([[\b(TODO|FIXME|BUG|HACK):]], true, 1)
end, { desc = "Search workspace for TODO/FIXME/HACK markers" })

vim.api.nvim_create_user_command("Eval", function()
    vscode.action("editor.debug.action.selectionToRepl")
end, { desc = "Evaluate selection or current line in the Debug Console" })

local function absolute_path(path)
    return path:match("^/") or path:match("^%a:[/\\]")
end

local function parse_reference(raw)
    local path, line, column, after =
        raw:match("^(.-)%((%d+),(%d+)%)()")
    if path and (raw:sub(after, after) == ":" or after > #raw) then
        return { path = path, line = tonumber(line), column = tonumber(column) }, after - 1
    end

    local symbol
    path, symbol = raw:match("^(.-)::([%a_][%w_]*)")
    if path then
        return { path = path, symbol = symbol, workspace_relative = true }, #raw
    end

    path, line, column, after = raw:match("^(.-):(%d+):(%d+)()")
    if not path then
        path, line, after = raw:match("^(.-):(%d+)()")
        column = "1"
    end
    if path and (after > #raw or raw:sub(after, after) == ":") then
        return {
            path = path,
            line = tonumber(line),
            column = tonumber(column),
            byte_column = true,
            workspace_relative = true,
        }, after - 1
    end

    return { path = raw }, #raw
end

local function valid_path(path)
    if path == "" or path:match("^%d%d%d%d%-%d%d%-%d%d")
        or path:match("^%d+:%d+") then
        return false
    end
    if path:find("://", 1, true) then
        return path:match("^file:///") ~= nil
    end
    if path:find(":", 1, true) and not path:match("^%a:[/\\]") then
        return false
    end
    return true
end

local function parse_location(text, cursor)
    -- Keep byte spans in the original text until component selection is complete.
    local function candidate(first, raw)
        local location, length = parse_reference(raw)
        if cursor < first - 1 or cursor >= first + length - 1
            or not valid_path(location.path) then
            return
        end
        location.position = math.min(cursor - first + 2, #location.path + 1)
        if text:sub(1, first - 1):match("%-+>%s*$") then
            location.workspace_relative = true
            location.byte_column = nil
        end
        return location
    end

    local function scan(pattern)
        local offset = 1
        while true do
            local _, last, first, raw = text:find(pattern, offset)
            if not last then return end
            local location = candidate(first, raw)
            if location then return location end
            offset = last + 1
        end
    end

    for _, quote in ipairs({ '"', "'", "`" }) do
        local location = scan(quote .. "()(.-)" .. quote)
        if location then return location end
    end

    for _, pattern in ipairs({ "%b()", "%b[]" }) do
        local offset = 1
        while true do
            local first, last = text:find(pattern, offset)
            if not first then break end
            local raw = text:sub(first + 1, last - 1)
            if absolute_path(raw) or raw:match("^file:///") then
                local location = candidate(first + 1, raw)
                if location then
                    if pattern == "%b()" and location.line then
                        location.byte_column = nil
                    end
                    return location
                end
            end
            offset = last + 1
        end
    end

    -- Standalone Windows paths may contain unquoted spaces and parentheses.
    local first, raw = text:match("^%s*()(%a:[/\\].-)%s*$")
    if first then
        local location = candidate(first, raw)
        if location then return location end
    end

    return scan([=[()([^%s"'`<>%[%]%(%){};,=]+%(%d+,%d+%)%:?)]=])
        or scan([=[()([^%s"'`<>%[%]%(%){};,=]+)]=])
end

local function normalize_location(location, browse)
    local path, position = location.path, location.position
    local uri = path:match("^file:///") ~= nil
    if uri then
        path = path:sub(8)
        position = math.max(1, position - 7)
    end
    if browse then
        local separator = path:find("[/\\]", position)
        if separator then path = path:sub(1, separator) end
        location.line, location.column, location.symbol = nil, nil, nil
    end
    if uri then
        path = vim.uri_decode(path):gsub("^/(%a:[/\\])", "%1")
    end
    location.path = path:gsub("\\+", "/")
    location.position = nil
    return location
end

local function open_path_in_vscode(location)
    vscode.eval_async([[
        const editor = vscode.window.activeTextEditor;
        if (!editor) throw new Error("No active editor");
        const current = editor.document.uri;
        const folders = vscode.workspace.workspaceFolders || [];
        const documentFolder = vscode.workspace.getWorkspaceFolder(current);
        const folder = documentFolder || (folders.length === 1 ? folders[0] : undefined);
        const fileEditor = ["file", "vscode-remote"].includes(current.scheme);
        const filesystem = fileEditor ? current : folder?.uri;
        if (!filesystem) throw new Error("Cannot determine filesystem; open a workspace folder");

        const candidates = [];
        const path = args.path;
        if (/^[A-Za-z]:\//.test(path) || path.startsWith("/")) {
            candidates.push(filesystem.with({
                path: /^[A-Za-z]:\//.test(path) ? "/" + path : path,
                query: "",
                fragment: ""
            }));
        } else {
            if (!args.workspace_relative && fileEditor && (documentFolder || folders.length === 0)) {
                candidates.push(vscode.Uri.joinPath(current, "..", path));
            }
            if (folder) candidates.push(vscode.Uri.joinPath(folder.uri, path));
        }
        if (!candidates.length) throw new Error("Cannot determine base directory for relative path");

        let target;
        let stat;
        for (const candidate of candidates) {
            try {
                stat = await vscode.workspace.fs.stat(candidate);
                target = candidate;
                break;
            } catch (error) {
                if (error.code !== "FileNotFound") throw error;
            }
        }
        if (!target) {
            throw new Error("Path not found. Tried: " + candidates.map(uri => uri.toString()).join(", "));
        }
        if (stat.type & vscode.FileType.Directory) {
            await vscode.commands.executeCommand("vscode.openFolder", target, { forceNewWindow: true });
            return;
        }

        const document = await vscode.workspace.openTextDocument(target);
        let position;
        if (args.line != null) {
            const start = document.validatePosition(new vscode.Position(args.line - 1, 0));
            let column = args.column - 1;
            if (args.byte_column) {
                const encoder = new TextEncoder();
                let bytes = 0;
                column = 0;
                for (const char of document.lineAt(start.line).text) {
                    const size = encoder.encode(char).length;
                    if (bytes + size > args.column - 1) break;
                    bytes += size;
                    column += char.length;
                }
            }
            position = document.validatePosition(new vscode.Position(start.line, column));
        } else if (args.symbol) {
            const escaped = args.symbol.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
            const definition = new RegExp(`^\\s*(?:async\\s+)?def\\s+${escaped}\\s*\\(`);
            const lines = document.getText().split(/\r?\n/);
            const line = lines.findIndex(text => definition.test(text));
            if (line < 0) throw new Error("Could not find function definition: " + args.symbol);
            position = new vscode.Position(line, lines[line].indexOf(args.symbol));
        }
        const opened = await vscode.window.showTextDocument(document, {
            viewColumn: args.side ? vscode.ViewColumn.Beside : editor.viewColumn,
            selection: position ? new vscode.Range(position, position) : undefined
        });
        if (position) {
            opened.revealRange(new vscode.Range(position, position), vscode.TextEditorRevealType.InCenter);
        }
    ]], { args = location })
end

local function open_under_cursor(side, browse)
    local ok, location = pcall(function()
        local parsed = parse_location(
            vim.api.nvim_get_current_line(),
            vim.api.nvim_win_get_cursor(0)[2]
        )
        return parsed and normalize_location(parsed, browse)
    end)
    if not ok then
        vim.notify(location, vim.log.levels.ERROR)
        return
    end
    if not location then
        vim.notify("No path under cursor", vim.log.levels.WARN)
        return
    end
    if location.line and (location.line < 1 or location.column < 1) then
        vim.notify("Invalid line or column", vim.log.levels.ERROR)
        return
    end
    location.side = side
    open_path_in_vscode(location)
end

vim.keymap.set("n", "gF", function()
    open_under_cursor(false)
end, { desc = "Open file or directory under cursor" })

vim.keymap.set("n", "gf", function()
    open_under_cursor(true)
end, { desc = "Open file under cursor to the side" })

vim.keymap.set("n", "gb", function()
    open_under_cursor(false, true)
end, { desc = "Browse path through cursor component" })

local function open_browser(url)
    vscode.eval_async([[
        if (!await vscode.env.openExternal(vscode.Uri.parse(args))) {
            throw new Error("Could not open browser");
        }
    ]], { args = url })
end

vim.keymap.set("v", "<leader>s", function()
    local lines = vim.fn.getregion(
        vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() }
    )
    local query = table.concat(lines, "\n"):gsub("^%s+", ""):gsub("%s+$", "")
    if query == "" then
        vim.notify("No text selected", vim.log.levels.WARN)
        return
    end
    local encoded = query:gsub("([^%w%-_%.~])", function(char)
        return string.format("%%%02X", char:byte())
    end)
    open_browser("https://www.google.com/search?q=" .. encoded)
end, { desc = "Search selection in browser" })

vim.keymap.set("n", "gj", function()
    local text = vim.api.nvim_get_current_line()
    local cursor = vim.api.nvim_win_get_cursor(0)[2]
    local offset = 1
    while true do
        local first, last = text:find("%f[%w][A-Z][A-Z0-9]*%-%d+%f[^%w]", offset)
        if not first then break end
        if cursor >= first - 1 and cursor < last then
            open_browser("https://uhlmann-servicedesk.co-hub.de/browse/" .. text:sub(first, last))
            return
        end
        offset = last + 1
    end
    vim.notify("No ticket under cursor", vim.log.levels.WARN)
end, { desc = "Open ticket under cursor" })
