// client.json and accounts.json are always written with mode 0600.
import { mkdirSync, readFileSync, renameSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

export type ClientCredentials = { clientId: string; clientSecret?: string };

export type AccountRecord = {
	email: string;
	name?: string;
	hostedDomain?: string;
	refreshToken?: string;
	accessToken?: string;
	expiresAt?: number;
	scopes: string[];
	addedAt: string;
	needsReauth?: boolean;
};

export type AccountStore = { active?: string; accounts: Record<string, AccountRecord> };

export function googleDir(): string {
	return join(process.env.PI_CODING_AGENT_DIR ?? join(homedir(), ".pi", "agent"), "google");
}

export function clientPath(): string {
	return join(googleDir(), "client.json");
}

export function accountsPath(): string {
	return join(googleDir(), "accounts.json");
}

function writePrivate(path: string, text: string): void {
	mkdirSync(googleDir(), { recursive: true, mode: 0o700 });
	// Renamed into place: another pi session reading a half-written file would see no accounts and save that.
	const tmp = `${path}.${process.pid}.tmp`;
	writeFileSync(tmp, text, { mode: 0o600 });
	renameSync(tmp, path);
}

function readJson(path: string): unknown {
	try {
		return JSON.parse(readFileSync(path, "utf8"));
	} catch {
		return undefined;
	}
}

const CLIENT_ID_PATTERN = /^[0-9]{6,}-[a-z0-9_-]+\.apps\.googleusercontent\.com$/i;

function parseClient(raw: unknown): ClientCredentials | undefined {
	if (!raw || typeof raw !== "object") return undefined;
	const outer = raw as Record<string, unknown>;
	const inner = (outer.installed ?? outer.web ?? outer) as Record<string, unknown>;
	const id = inner.client_id ?? inner.clientId;
	if (typeof id !== "string" || !id) return undefined;
	if (!CLIENT_ID_PATTERN.test(id.trim())) {
		throw new Error(
			`"${id.trim().slice(0, 60)}" is not a Google OAuth client ID (expected something like 1234567890-abc.apps.googleusercontent.com).`,
		);
	}
	const secret = inner.client_secret ?? inner.clientSecret;
	return { clientId: id.trim(), clientSecret: typeof secret === "string" && secret ? secret : undefined };
}

export function loadClient(): ClientCredentials | undefined {
	const env = process.env.GOOGLE_OAUTH_CLIENT_ID;
	if (env) return { clientId: env, clientSecret: process.env.GOOGLE_OAUTH_CLIENT_SECRET || undefined };
	return parseClient(readJson(clientPath()));
}

export function saveClient(raw: unknown): ClientCredentials {
	const creds = parseClient(raw);
	if (!creds) {
		throw new Error(
			"No client_id found. Paste the JSON you downloaded from Google Cloud (or just the client ID, then the secret).",
		);
	}
	writePrivate(clientPath(), `${JSON.stringify(creds, null, 2)}\n`);
	return creds;
}

export function loadAccounts(): AccountStore {
	const raw = readJson(accountsPath()) as Partial<AccountStore> | undefined;
	const accounts = raw?.accounts && typeof raw.accounts === "object" ? (raw.accounts as AccountStore["accounts"]) : {};
	const active = typeof raw?.active === "string" && accounts[raw.active] ? raw.active : Object.keys(accounts)[0];
	return { active, accounts };
}

export function saveAccounts(store: AccountStore): void {
	writePrivate(accountsPath(), `${JSON.stringify(store, null, 2)}\n`);
}

export function upsertAccount(record: AccountRecord, options: { makeActive?: boolean } = {}): AccountStore {
	const store = loadAccounts();
	store.accounts[record.email] = record;
	if (options.makeActive || !store.active) store.active = record.email;
	saveAccounts(store);
	return store;
}

export function patchAccount(email: string, patch: Partial<AccountRecord>): AccountRecord {
	const store = loadAccounts();
	const record = store.accounts[email];
	if (!record) throw new Error(`Unknown Google account "${email}".`);
	Object.assign(record, patch);
	saveAccounts(store);
	return record;
}

export function setActive(email: string): AccountStore {
	const store = loadAccounts();
	if (!store.accounts[email]) throw new Error(`Unknown account ${email}`);
	store.active = email;
	saveAccounts(store);
	return store;
}

export function removeAccount(email: string): AccountStore {
	const store = loadAccounts();
	delete store.accounts[email];
	if (store.active === email) store.active = Object.keys(store.accounts)[0];
	saveAccounts(store);
	return store;
}

export function accountEmails(): string[] {
	return Object.keys(loadAccounts().accounts).sort();
}
