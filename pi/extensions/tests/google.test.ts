// Runs in `nix flake check` against a stubbed fetch and a temporary account store.
import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { homedir, tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { driveQuery, forceRefresh } from "../google-workspace/api.ts";
import { loadAccounts, removeAccount, saveAccounts, type AccountRecord } from "../google-workspace/store.ts";
import { googleTools } from "../google-workspace/tools.ts";

const dir = mkdtempSync(join(tmpdir(), "google-test-"));
process.env.PI_CODING_AGENT_DIR = dir;
process.env.GOOGLE_OAUTH_CLIENT_ID = "client";

const account = (email: string, extra: Partial<AccountRecord> = {}): AccountRecord => ({
	email,
	scopes: [],
	addedAt: "now",
	refreshToken: email,
	...extra,
});
const seed = (...records: AccountRecord[]) =>
	saveAccounts({ active: records[0]!.email, accounts: Object.fromEntries(records.map((r) => [r.email, r])) });
const stubFetch = (handler: (url: string, init: RequestInit) => Promise<Response> | Response) => {
	globalThis.fetch = (async (url: string, init: RequestInit = {}) => handler(String(url), init)) as typeof fetch;
};
const run = (name: string, params: Record<string, unknown>, ctx: unknown = { hasUI: false }) => {
	const tool = googleTools.find((candidate) => candidate.name === name) as unknown as {
		execute(...args: unknown[]): Promise<{ details: Record<string, unknown> }>;
	};
	return tool.execute("id", params, undefined, undefined, ctx);
};

test("parallel refreshes keep each other's tokens", async () => {
	seed(account("a"), account("b"));
	stubFetch(async (_url, init) => {
		const slow = (init.body as URLSearchParams).get("refresh_token") === "b";
		await new Promise((resolve) => setTimeout(resolve, slow ? 40 : 5));
		return Response.json({ access_token: "new", expires_in: 3600 });
	});
	await Promise.all([forceRefresh("a"), forceRefresh("b")]);
	assert.deepEqual(
		Object.values(loadAccounts().accounts).map((record) => record.accessToken),
		["new", "new"],
	);
});

test("only a rejected grant asks for re-authentication", async () => {
	seed(account("a"));
	stubFetch(() => {
		throw new TypeError("offline");
	});
	await assert.rejects(forceRefresh("a"));
	assert.equal(loadAccounts().accounts.a!.needsReauth, undefined);

	stubFetch(() => Response.json({ error: "invalid_grant" }, { status: 400 }));
	await assert.rejects(forceRefresh("a"));
	assert.equal(loadAccounts().accounts.a!.needsReauth, true);
});

test("an account removed during a refresh stays removed", async () => {
	seed(account("a"), account("b"));
	stubFetch(() => {
		removeAccount("b");
		return Response.json({ access_token: "new", expires_in: 3600 });
	});
	await assert.rejects(forceRefresh("b"));
	assert.deepEqual(Object.keys(loadAccounts().accounts), ["a"]);
});

test("drive queries escape quotes and backslashes", () => {
	assert.equal(driveQuery({ fullText: "it's a\\" }), "trashed = false and fullText contains 'it\\'s a\\\\'");
	assert.equal(driveQuery({ mimeType: "image/" }), "trashed = false and mimeType contains 'image/'");
});

test("a converted upload sends the source type and asks for the Google type", async () => {
	seed(account("a", { accessToken: "t", expiresAt: Date.now() + 3_600_000 }));
	const source = join(dir, "notes.md");
	writeFileSync(source, "# hi");
	let mediaType: string | undefined;
	let metadata: { mimeType?: string } = {};
	stubFetch((url, init) => {
		if (url.includes("uploadType=resumable")) {
			mediaType = (init.headers as Record<string, string>)["x-upload-content-type"];
			metadata = JSON.parse(String(init.body));
			return new Response("", { headers: { location: "https://upload.test/session" } });
		}
		if (url.startsWith("https://upload.test")) return Response.json({ id: "1", name: "notes.md" });
		return Response.json({ files: [] });
	});
	await run("google_drive_write", { action: "upload", local_path: source, convert_to: "doc" });
	assert.equal(mediaType, "text/markdown");
	assert.equal(metadata.mimeType, "application/vnd.google-apps.document");
});

test("exports expand ~ and keep a binary file's own name", async () => {
	process.env.HOME = dir;
	assert.equal(homedir(), dir);
	seed(account("a", { accessToken: "t", expiresAt: Date.now() + 3_600_000 }));
	stubFetch((url) =>
		url.includes("alt=media")
			? new Response("bytes")
			: Response.json({ id: "x".repeat(25), name: "photo.png", mimeType: "image/png" }),
	);
	const result = await run("google_drive_export", { file: "x".repeat(25), to: "~/" });
	assert.equal(result.details.path, join(dir, "photo.png"));
	assert.equal(readFileSync(join(dir, "photo.png"), "utf8"), "bytes");
});

test("permanent deletes need a person to agree", async () => {
	seed(account("a", { accessToken: "t", expiresAt: Date.now() + 3_600_000 }));
	const id = "x".repeat(25);
	let deletes = 0;
	stubFetch((_url, init) => {
		if (init.method === "DELETE" || init.method === "POST") deletes++;
		return Response.json({ id, name: "plan", mimeType: "text/plain" });
	});
	const calls: Array<[string, Record<string, unknown>]> = [
		["google_drive_write", { action: "delete", file: id }],
		["google_api", { method: "DELETE", url: `https://www.googleapis.com/drive/v3/files/${id}` }],
		["google_api", { method: "POST", url: "https://gmail.googleapis.com/gmail/v1/users/me/messages/batchDelete" }],
		["google_api", { method: "POST", url: "https://www.googleapis.com/calendar/v3/calendars/primary/clear" }],
	];
	const answer = (yes: boolean) => ({ hasUI: true, ui: { confirm: async () => yes } });
	for (const [name, params] of calls) {
		await assert.rejects(run(name, params));
		await assert.rejects(run(name, params, answer(false)));
		assert.equal(deletes, 0);
		await run(name, params, answer(true));
		assert.equal(deletes, 1);
		deletes = 0;
	}
});
