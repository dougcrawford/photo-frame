{{ define "implement" -}}
## Mode: implement

{{ $skipPlan := false }}{{ range .issue.labels }}{{ if eq (lower .) "dont-plan" }}{{ $skipPlan = true }}{{ end }}{{ end -}}
{{ if and $skipPlan (ne (lower .issue.state) "approved") -}}
Implement the issue.
{{- else -}}
The project's maintainers approved a plan for this issue. Follow `.atc/plan.md` if it
exists, otherwise the plan comment on the issue, and take their comments into account.
{{- end }}

1. Make the change, with tests, in the style of the surrounding code.
2. Run the project's tests and fix what fails.
3. Do not commit. Write the pull request description to `.atc/pr.md`: the first line is
   the pull request title (start it with {{ .issue.identifier }}), then a blank line, then
   what changed and why. Do not use closing keywords such as "Closes" or "Fixes".

When you are done, finish by running exactly:

    mkdir -p .sortie && printf '%s\n' "needs-human-review" "Implemented {{ .issue.identifier }}; see .atc/pr.md." > .sortie/status
{{- end }}
