-- Optional Studio-only diagnostic tail, append to the demo only for a
-- user-approved physical Ctrl+K/F4 retest. Reads aggregate action counters
-- from the library, never listens to raw keyboard input or stores typed text.
if game:GetService("RunService"):IsStudio() then
    local HS = game:GetService("HttpService")
    local wasEnabled = ui:GetSearchShortcutDiagnostics().Enabled
    if not wasEnabled then
        assert(ui:SetSearchShortcutDiagnostics(true))
    end
    local before = ui:GetSearchShortcutDiagnostics()
    print(
        "ETHEREAL_SHORTCUT_PROBE_READY|"
            .. HS:JSONEncode({ fallback = ui:GetSearchFallbackKey(), seconds = 60, baseline = before })
    )
    task.spawn(function()
        local previous = HS:JSONEncode(before)
        for _ = 1, 240 do
            task.wait(0.25)
            if not ui.Root.Parent then
                break
            end
            local aggregate = ui:GetSearchShortcutDiagnostics()
            local encoded = HS:JSONEncode(aggregate)
            if encoded ~= previous then
                local w = ui:GetFocusedWindow()
                print("ETHEREAL_SHORTCUT_PROBE|" .. HS:JSONEncode({
                    aggregate = aggregate,
                    focusedWindow = w ~= nil,
                    searchOpen = w and w.Search:IsOpen() or false,
                }))
                previous = encoded
            end
        end
        print("ETHEREAL_SHORTCUT_PROBE_DONE|" .. HS:JSONEncode(ui:GetSearchShortcutDiagnostics()))
        if not wasEnabled then
            ui:SetSearchShortcutDiagnostics(false)
        end
    end)
end
