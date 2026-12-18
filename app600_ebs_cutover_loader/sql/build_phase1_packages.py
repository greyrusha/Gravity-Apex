"""Generate and statically verify the App 600 Phase 1 package from its upstream source."""

from hashlib import sha256
from pathlib import Path
import re
from tempfile import NamedTemporaryFile


SQL_DIR = Path(__file__).resolve().parent
SOURCE = SQL_DIR.parents[1] / "sql" / "02_xxcr_packages.sql"
TARGET = SQL_DIR / SOURCE.name
PATCH = SQL_DIR / "phase1_packages.patch"
SOURCE_HASH = "37d4927a27da8430f1ae4182f7ad134acbd94600a7ffacf353fa71a401cae4cd"
DRAFT_HASH = "520d6cdc675757346ad8b2382ac6a3f4f812a26f7e61faeead10cb372568a567"

HELPERS = ("normalize_db_link", "ebs_instance_code", "assert_db_link_exists", "update_project_db_link")
REMOTE_ROUTINES = (
    "get_balancing_segment_num", "refresh_ou_cache", "refresh_ebs_ref_lovs",
    "extract_project_data", "catchup_project_data", "enrich_project_api_data",
    "refresh_contact_responsibilities", "refresh_site_activity", "validate_project",
)
SQL_TOKENS = re.compile(
    r"--[^\n]*|/\*.*?\*/|\bq'\[.*?\]'|\bq'\{.*?\}'|\bq'\(.*?\)'|\bq'<.*?>'|"
    r"\bq'(?P<delimiter>[^\s]).*?(?P=delimiter)'|'(?:''|[^'])*'|\"(?:\"\"|[^\"])*\"",
    re.IGNORECASE | re.DOTALL,
)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def apply_patch(source, patch):
    """Apply the checked-in unified diff exactly, without fuzzy matching."""
    lines = source.splitlines(keepends=True)
    result = []
    position = 0
    hunks = re.split(r"(?m)^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@\n", patch)
    require(len(hunks) > 1, "Phase 1 patch has no hunks")
    for old_start, old_count, new_start, new_count, hunk in zip(
        hunks[1::5], hunks[2::5], hunks[3::5], hunks[4::5], hunks[5::5], strict=True
    ):
        old_count = int(old_count or 1)
        new_count = int(new_count or 1)
        start = int(old_start) - bool(old_count)
        require(position <= start <= len(lines), f"Invalid hunk position at source line {old_start}")
        result.extend(lines[position:start])
        require(len(result) == int(new_start) - bool(new_count), f"Invalid output position at line {new_start}")
        edits = hunk.splitlines(keepends=True)
        require(all(line[0] in " +-" for line in edits), f"Invalid hunk at source line {old_start}")
        expected = [line[1:] for line in edits if line[0] != "+"]
        replacement = [line[1:] for line in edits if line[0] != "-"]
        require(len(expected) == old_count and len(replacement) == new_count,
                f"Invalid hunk length at source line {old_start}")
        position = start + old_count
        require(lines[start:position] == expected, f"Patch mismatch at source line {old_start}")
        result.extend(replacement)
    result.extend(lines[position:])
    return "".join(result)


def mask_literals_and_comments(sql):
    return SQL_TOKENS.sub(lambda match: re.sub(r"[^\n]", " ", match[0]), sql)


def routine(body, name):
    match = re.search(rf"(?ms)^  (?:function|procedure) {name}\b.*?^  end {name};", body)
    require(match is not None, f"Missing package body routine {name}")
    return match[0]


def verify(sql):
    spec, body = sql.split("create or replace package body xxcr_rollout_pkg as", 1)
    code = mask_literals_and_comments(sql)
    static_links = [line for line in code.splitlines() if re.search(r"@\s*adg\b", line, re.I)]
    require(not static_links, f"Found {len(static_links)} static @adg SQL lines")
    require(not re.search(r"@\s*(?:#LINK#|tms(?:_dtrxi4)?)\b", code, re.I)
            and "@#LINK#" not in code, "Found a static remote link or unquoted link placeholder")

    for name in HELPERS:
        require(re.search(rf"(?m)^  (?:function|procedure) {name}\(", spec) is not None,
                f"Missing package specification declaration {name}")
        routine(body, name)
    normalize = routine(body, "normalize_db_link")
    instance_code = routine(body, "ebs_instance_code")
    for link, instance in (("ADG", "PTRXI"), ("TMS", "TTRXI"), ("TMS_DTRXI4", "DTRXI4")):
        require(f"in ('{link}', '{instance}') then\n      return '{link}';" in normalize
                and f"when '{link}' then '{instance}'" in instance_code, f"Missing EBS mapping {instance}")
    require("raise_application_error(-20590," in normalize, "Missing invalid-link error")
    require("from all_db_links" in routine(body, "assert_db_link_exists"), "Missing link existence check")
    require("set db_link_name = l_link" in routine(body, "update_project_db_link"), "Missing project link update")

    remote_queries = 0
    for name in REMOTE_ROUTINES:
        unit = routine(body, name)
        templates = [token for token in SQL_TOKENS.finditer(unit) if token[0].lower().startswith("q'")
                     and "@#LINK#" in token[0]]
        require(templates and "normalize_db_link(" in unit and "assert_db_link_exists(l_link);" in unit,
                f"Missing allowlisted routing in {name}")
        for token in templates:
            tail = unit[token.end():]
            require(re.match(r"\)?,\s*'@#LINK#',\s*'@'\s*\|\|\s*lower\(l_link\)\)", tail),
                    f"Unrouted remote SQL template in {name}")
            statement, _, rest = tail.partition(";")
            if "'#IDS#'" in statement:
                execution = re.search(r"\bexecute immediate l_sql\b([^;]*);", rest)
                require(execution is not None, f"Missing dynamic SQL execution in {name}")
                statement = execution[1]
            using = re.search(r"\busing\s+(.*)", statement, re.DOTALL)
            values = using[1].split(",") if using else []
            binds = re.findall(r":\w+", mask_literals_and_comments(token[0][3:-2]))
            require(len(binds) == len(values), f"Dynamic SQL bind count mismatch in {name}")
        remote_queries += len(templates)

    for name in (*REMOTE_ROUTINES[:3], "create_project"):
        require(re.search(rf"(?ms)^  (?:function|procedure) {name}\([^)]*"
                          r"p_db_link_name\s+in\s+varchar2\s+default 'ADG'\s*\)", spec),
                f"Missing optional link argument on {name}")
    require("l_key := l_link || ':' || p_coa_id;" in routine(body, "get_balancing_segment_num"),
            "Balancing segment cache is missing the EBS link key")
    create_project = routine(body, "create_project")
    require("db_link_name,\n      src_org_id," in create_project and "\n      l_link,\n      p_src_org_id," in create_project,
            "create_project does not persist the normalized link")

    for name in ("extract_project_data", "catchup_project_data"):
        joins = re.findall(r"from apps\.hz_cust_profile_amts@#LINK# cpa\s+"
                           r"join apps\.hz_customer_profiles@#LINK# cp\s+"
                           r"on cp\.cust_account_profile_id = cpa\.cust_account_profile_id\s+and cp\.status = 'A'",
                           routine(body, name))
        require(len(joins) == 2, f"Expected two active profile joins in {name}")

    duplicate = routine(body, "resolve_duplicate")
    require(re.search(r"action_code\s*=\s*'EXTEND_OU'", duplicate) and "'NEW_ACCT'" not in duplicate,
            "Duplicate restoration does not use EXTEND_OU exclusively")
    workbook = routine(body, "generate_connected_xlsx")
    require(re.findall(r"l_lov_cols\(1\)\(\d+\) := '([^']+)';", workbook) == ["EXTEND_OU", "SKIP"],
            "Unexpected workbook customer action list")
    styles = {"D": ("action_code", 6), "N": ("tgt_credit_currency", 6), "O": ("tgt_overall_credit_limit", 7),
              "P": ("tgt_trx_credit_limit", 7), "Y": ("tgt_credit_currency", 6),
              "Z": ("tgt_overall_credit_limit", 7), "AA": ("tgt_trx_credit_limit", 7)}
    for column, (field, style) in styles.items():
        require(re.search(rf"add_(?:str|num)\('{column}' \|\| l_rn, r\.{field}, {style}\);", workbook),
                f"Missing reference style for {field} in column {column}")

    upload = routine(body, "process_excel_upload")
    require("Creating new customer accounts (NEW_ACCT) is out of scope; only EXTEND_OU or SKIP is supported." in upload,
            "Missing explicit NEW_ACCT upload error")
    require("Inline credit limits are read-only; edit credit limits on sheet 5_Multi_Curr_Credit." in upload,
            "Missing explicit inline credit upload error")
    for entity in ("CUSTOMER", "SITE_USE"):
        # Calls span three lines and must independently mark their row as invalid.
        checks = re.findall(rf"check_inline_credit_limit\(l_(?:cred|trx)_str,[^;]*?'{entity}'[^;]*?l_cell_err\);", upload)
        require(len(checks) == 2, f"Missing both inline credit upload checks for {entity}")

    validation = routine(body, "validate_project")
    for error, stage, entity, predicates in (
        ("VAL-100", "1_STRUCTURAL", "CUSTOMER", ("'EXTEND_OU'", "src_cust_account_id is null", "src_party_id is null")),
        ("VAL-309", "3_EBS_TARGET_RULES", "SITE_USE", ("'BILL_TO'", "tgt_overall_credit_limit", "src_overall_credit_limit",
         "tgt_trx_credit_limit", "src_trx_credit_limit", "pa.stg_site_use_id = su.stg_site_use_id", "pa.include_yn = 'Y'")),
    ):
        rule = next((statement for statement in validation.split(";") if f"'{error}'" in statement), "")
        require(all(value in rule for value in (f"'{stage}', '{entity}'", f"'ERROR', '{error}'", *predicates)),
                f"Missing or incomplete {error} validation")

    return remote_queries


def main():
    source_path = SOURCE.resolve(strict=True)
    require(TARGET.resolve() != source_path, "Output path resolves to the upstream source")
    source_bytes = source_path.read_bytes()
    source_stat = source_path.stat()
    digest = sha256(source_bytes).hexdigest()
    require(digest == SOURCE_HASH, f"Unexpected upstream SHA-256: {digest}")
    source = source_bytes.decode("utf-8").replace("\r\n", "\n")
    sql = apply_patch(source, PATCH.read_text(encoding="utf-8"))
    queries = verify(sql)
    output = sql.replace("\n", "\r\n").encode("utf-8")

    existing = TARGET.read_bytes() if TARGET.exists() else None
    if existing != output:
        require(existing is None or sha256(existing).hexdigest() == DRAFT_HASH,
                "Output has changed since review; refusing to overwrite it")
        with NamedTemporaryFile(dir=SQL_DIR, delete=False) as temporary:
            staged = Path(temporary.name)
            temporary.write(output)
        try:
            staged.replace(TARGET)
        finally:
            staged.unlink(missing_ok=True)

    require(TARGET.read_bytes() == output, "Generated file differs from verified output")
    require(source_path.read_bytes() == source_bytes and source_path.stat().st_mtime_ns == source_stat.st_mtime_ns,
            "Upstream source bytes or modification time changed")
    print("Static @adg SQL lines: 0")
    print(f"Allowlisted dynamic SQL: {queries} templates across {len(REMOTE_ROUTINES)} routines, bind counts match")
    print(f"Package helpers: {len(HELPERS)} present in specification and body")
    print("D-01: EXTEND_OU restoration, action LOV/style, NEW_ACCT upload error, VAL-100 verified")
    print("D-02: 4 active-profile joins, credit reference styles, both upload guards, VAL-309 verified")
    print(f"Upstream source unchanged; SHA-256: {digest}")
    print(f"Generated SQL SHA-256: {sha256(output).hexdigest()}")


if __name__ == "__main__":
    main()
