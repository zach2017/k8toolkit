# Settings for PSScriptAnalyzer (used by tests/pester/run.ps1 psscriptanalyzer).
# Errors fail the check. Warnings are counted and listed in the log.
@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        # The library keeps its state and options in $global: on purpose: every
        # script runs in its own process, so nothing leaks between tasks.
        'PSAvoidGlobalVars',
        # Verb functions are named after the words of the task language
        # (Invoke-TkCapply ...), and confirmation is handled by the toolkit's
        # own --yes / --dry-run, not by -WhatIf.
        'PSUseShouldProcessForStateChangingFunctions',
        'PSUseSingularNouns',
        'PSUseApprovedVerbs',
        # Generated scripts pass words positionally to the verb functions.
        'PSAvoidUsingPositionalParameters',
        'PSReviewUnusedParameter'
    )
}
