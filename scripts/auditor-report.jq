# Whether the Symfony Security Auditor's JSON report covers at least one file. When the audit aborts, for instance because
# the sign-in is refused, it still writes a report, with no finding and the best grade.
any(.coverage[]; .stage == "attacker" and (.status == "analyzed" or .status == "cached"))
