const generic = new Set([
    "a", "an", "the", "and", "for", "in", "of", "on", "to", "with",
    "check", "debug", "explore", "fix", "improve", "investigate", "review", "shorten",
    "github", "copilot", "issue", "issues", "pr", "pull", "request",
]);

export function _dots_tab_name(title) {
    const text = title.replace(/^\d{6}-/, "").toLowerCase();
    const issue = text.match(/(?:#|\b(?:issues?|pr|pull(?: request)?)[\s:/#-]+)(\d+)\b/);
    if (issue) return "#" + issue[1];

    const words = text.match(/[\p{L}\p{N}]+/gu) ?? [];
    const topics = words.filter((word) => !generic.has(word));
    const first = topics[0] ?? words[0] ?? "new";
    const pair = topics.slice(0, 2).join("-");
    if (topics.length > 1 && Array.from(pair).length <= 10) return pair;
    return Array.from(first).slice(0, 10).join("");
}
