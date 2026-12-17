// Writes the draft notes of a release. Needs a signed-in gh.
//   node .github/release/notes.mjs v0.19.0
// A tag that does not exist yet gives a preview of the current commit.
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

const SECTIONS = [
  ["Features", ["feat"]],
  ["Fixes", ["fix"]],
  ["Performance", ["perf"]],
  ["Translations", ["i18n"]],
  ["Documentation", ["docs"]],
  ["Maintenance", ["build", "chore", "ci", "refactor", "revert", "style", "test"]],
  ["Other", ["other"]],
];
const ACRONYMS = new Set(["api", "ci", "mcp", "oidc"]);
const HIDDEN = /^(chore(\(\w+\))?: (bump|update) (the )?(version|build number)|Merge (remote-tracking )?branch)/;

const run = (command, ...args) =>
  execFileSync(command, args, { encoding: "utf8", maxBuffer: 64 * 1024 * 1024 }).trim();
const lines = (text) => text.split("\n").filter(Boolean);
// Leaves names such as iPhone alone
const capitalize = (text) => text.replace(/^[a-z](?![A-Z])/, (letter) => letter.toUpperCase());

const tag = process.argv[2];
if (!/^v\d/.test(tag ?? "")) {
  console.error("Usage: node .github/release/notes.mjs <tag>");
  process.exit(1);
}
const isPrerelease = tag.includes("-");
const repo = process.env.GITHUB_REPOSITORY ?? "ZhFahim/anchor";
const owner = repo.split("/")[0];

// -----------------------------------------------------------------------------
// Commits since the previous release
// -----------------------------------------------------------------------------
const head = lines(run("git", "tag", "--list", tag)).length ? tag : "HEAD";
const tags = ["tag", "--merged", head, "--sort=-version:refname", "--list", "v*"];
const previous = lines(run("git", "-c", "versionsort.suffix=-", ...tags))
  .filter((name) => name !== tag)
  .find((name) => isPrerelease || !name.includes("-"));

// First parents only, so a merged pull request counts once
const range = previous ? `${previous}..${head}` : head;
const commits = lines(run("git", "log", "--first-parent", "--format=%H %s", range)).map((line) => ({
  sha: line.slice(0, 40),
  title: line.slice(41),
}));

// -----------------------------------------------------------------------------
// Pull requests
// -----------------------------------------------------------------------------
function findPullRequests(shas) {
  const [repoOwner, name] = repo.split("/");
  const fields = shas.map(
    (sha, index) => `c${index}: object(oid: "${sha}") { ... on Commit {
      associatedPullRequests(first: 5) { nodes {
        number title merged author { login __typename } repository { nameWithOwner }
      } }
    } }`,
  );
  const query = `{ repository(owner: "${repoOwner}", name: "${name}") { ${fields.join("\n")} } }`;
  const { data } = JSON.parse(run("gh", "api", "graphql", "-f", `query=${query}`));
  return shas.map((_, index) =>
    data.repository[`c${index}`]?.associatedPullRequests.nodes.find(
      (pull) => pull.merged && pull.repository.nameWithOwner === repo,
    ),
  );
}

const pulls = [];
for (let start = 0; start < commits.length; start += 50) {
  pulls.push(...findPullRequests(commits.slice(start, start + 50).map(({ sha }) => sha)));
}

// -----------------------------------------------------------------------------
// Notes
// -----------------------------------------------------------------------------
const sections = new Map(SECTIONS.map(([title]) => [title, []]));
const contributors = new Set();
const listedPulls = new Set();

commits.forEach((commit, index) => {
  const pull = pulls[index];
  if (pull ? listedPulls.has(pull.number) : HIDDEN.test(commit.title)) return;

  let reference = commit.sha.slice(0, 7);
  if (pull) {
    listedPulls.add(pull.number);
    reference = `#${pull.number}`;
    const { login, __typename: kind } = pull.author ?? {};
    if (login && login !== owner && kind === "User") {
      contributors.add(login);
      reference = `by @${login} in ${reference}`;
    }
  }

  const title = (pull?.title ?? commit.title).replace(/[\s.:]+$/, "").replaceAll("<", "&lt;");
  const [, type, scope, breaking, summary] =
    title.match(/^([a-z]+)(?:\(([^)]+)\))?(!)?: (.+)$/) ?? [];
  const kind = scope === "i18n" ? scope : type;
  const [section] = SECTIONS.find(([, types]) => types.includes(kind)) ?? ["Other"];
  const scopeName = ACRONYMS.has(scope) ? scope.toUpperCase() : capitalize(scope ?? "");
  const text = [
    breaking && "**Breaking:**",
    section !== "Other" && kind !== scope && scopeName && `${scopeName}:`,
    section === "Other" ? title : summary,
  ];
  sections.get(section).push(`- ${capitalize(text.filter(Boolean).join(" "))} ${reference}`);
});

const names = [...contributors].reverse().map((login) => `@${login}`);
const values = {
  THANKS: names.length ? `Thanks to ${new Intl.ListFormat("en").format(names)} for contributing!` : "",
  CHANGES:
    [...sections]
      .filter(([, items]) => items.length)
      .map(([title, items]) => `#### ${title}\n\n${items.join("\n")}`)
      .join("\n\n") || "No changes in this release.",
  COMPARE_URL: previous
    ? `https://github.com/${repo}/compare/${previous}...${tag}`
    : `https://github.com/${repo}/commits/${tag}`,
};

const template = path.join(import.meta.dirname, isPrerelease ? "prerelease.md" : "stable.md");
const notes = fs
  .readFileSync(template, "utf8")
  .replace(/\{\{(\w+)\}\}/g, (_, key) => values[key])
  .replace(/\n{3,}/g, "\n\n");
process.stdout.write(notes);
