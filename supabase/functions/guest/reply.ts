// What a request is answered with before it becomes a Response: a status and
// a JSON body. A refusal is {"error": "<code>"} (outcomes.ts).

import { type ErrorCode, STATUS } from "./outcomes.ts";

export type Reply = { status: number; body: unknown };

export const ok = (body: unknown): Reply => ({ status: 200, body });
export const refuse = (code: ErrorCode): Reply => ({ status: STATUS[code], body: { error: code } });
