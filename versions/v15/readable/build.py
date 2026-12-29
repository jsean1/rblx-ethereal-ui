from pathlib import Path
import re,json
p=Path(__file__).resolve().parent
core=(p/'Core.luau').read_text()
mods=['Controls','Display','Overlays','Charts','Blocks']
out=[core]
for m in mods:
    code=(p/(m+'.luau')).read_text()
    out.append('\n-- ===== '+m+' =====\nregister((function()\n'+code+'\nend)())\n')
out.append('''
-- Upstream names and aliases (native equivalent, not a drop-in React API).
alias("Dialog","Modal")
alias("ContextMenuBox","ContextMenu")
alias("DropdownMenu","Dropdown")
alias("FileDropzone","FileUpload")
alias("ToastCard","Toast")
alias("OtpInput","OTPInput")
alias("DateCalendar","Calendar")
alias("Sheet","Drawer")
alias("AreaStatisticChart","AreaChart")
alias("BarStatisticChart","BarChart")
alias("LineStatisticChart","LineChart")
alias("DonutStatisticChart","DonutChart")
alias("RadialStatisticChart","RadialChart")
alias("HeatmapStatisticChart","HeatmapChart")
alias("SidebarShell","Sidebar")
alias("MultiMetricGrid","MetricGrid")
alias("EnterpriseDataTable","DataTable")
alias("AdvancedFilterBar","FilterBar")
alias("UserProfileFormBlock","ProfileForm")
alias("TeamRbacTableBlock","TeamMembers")
alias("SecurityPasswordFormBlock","SecuritySettings")
alias("BillingPlanCardBlock","BillingCard")
alias("AiChatThread","AIChatThread")
alias("ExecutiveAnalyticsTemplate","AnalyticsDashboard")
alias("ControlTowerTemplate","CustomerDirectory")
alias("WorkspaceSettingsTemplate","WorkspaceSettings")
alias("AiAgentWorkspaceTemplate","AIAgentCommandCenter")
alias("FintechTradingDeskTemplate","FintechTradingDesk")
alias("CrmPipelineTemplate","CRMDealPipeline")
return UI
''')
(p/'EtherealUI.luau').write_text(''.join(out))
print(p/'EtherealUI.luau', (p/'EtherealUI.luau').stat().st_size)
