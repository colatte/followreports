/// Reads the signed-in account from what instagram.com itself loads. The
/// endpoint that gave it, `/api/v1/users/<id>/info/`, now answers every web
/// session with an empty 429.
enum ProfilePageScript {
    /// Runs before the site's own scripts and only listens: it sends nothing and changes no answer.
    static let observer = """
        (() => {
            const seen = { bodies: [], refused: false, answered: false };
            window.__followReports = seen;
            const isQuery = (url) => /graphql/.test(String(url));
            const keep = (status, text) => {
                if (status === 429) seen.refused = true;
                if (status === 200) seen.answered = true;
                if (/"(follower_count|edge_followed_by)"/.test(text)) seen.bodies.push(text);
            };
            const { open, send } = XMLHttpRequest.prototype;
            const queries = new WeakSet();
            XMLHttpRequest.prototype.open = function (method, url) {
                if (isQuery(url)) queries.add(this);
                return open.apply(this, arguments);
            };
            XMLHttpRequest.prototype.send = function () {
                if (queries.has(this)) {
                    this.addEventListener("load", () => {
                        const isText = this.responseType === "" || this.responseType === "text";
                        keep(this.status, isText ? this.responseText : JSON.stringify(this.response) ?? "");
                    });
                }
                return send.apply(this, arguments);
            };
            const originalFetch = window.fetch;
            window.fetch = async function (input) {
                const response = await originalFetch.apply(this, arguments);
                if (isQuery(input?.url ?? input)) {
                    response.clone().text().then((text) => keep(response.status, text), () => {});
                }
                return response;
            };
        })();
        """

    /// Answers in the shape of the old endpoint. `needsCounts` is false on the
    /// home page, which names the account but does not count its followers.
    static let account = """
        const seen = window.__followReports ?? { bodies: [] };
        const parse = (text) => {
            const json = text.replace(/^for \\(;;\\);/, "");
            try { return [JSON.parse(json)]; } catch {}
            // Some answers come as one JSON document per line.
            return json.split("\\n").flatMap((line) => { try { return [JSON.parse(line)]; } catch { return []; } });
        };
        const read = (value) => {
            const followers = value.follower_count ?? value.edge_followed_by?.count;
            const following = value.following_count ?? value.edge_follow?.count;
            const isAccount = [value.pk, value.id, value.pk_id].some((id) => id != null && String(id) === accountID);
            if (!isAccount || typeof value.username !== "string") return null;
            if (needsCounts && !(Number.isInteger(followers) && Number.isInteger(following))) return null;
            return {
                pk: accountID, username: value.username, full_name: value.full_name ?? null,
                profile_pic_url: value.profile_pic_url ?? null,
                follower_count: followers ?? 0, following_count: following ?? 0,
            };
        };
        const find = (roots) => {
            const pending = [...roots];
            while (pending.length) {
                const value = pending.pop();
                if (!value || typeof value !== "object") continue;
                const user = Array.isArray(value) ? null : read(value);
                if (user) return user;
                for (const child of Object.values(value)) pending.push(child);
            }
            return null;
        };
        const deadline = Date.now() + timeout * 1000;
        do {
            const embedded = [...document.querySelectorAll('script[type="application/json"]')]
                .map((script) => script.textContent).filter((text) => text.includes(accountID));
            const user = find([...seen.bodies, ...embedded].flatMap(parse));
            if (user) return { status: 200, body: JSON.stringify({ user }) };
            await new Promise((resolve) => setTimeout(resolve, 500));
        } while (Date.now() < deadline);
        // The site asks for many things at once: only when all are refused is it a limit.
        return { status: seen.refused && !seen.answered ? 429 : 200, body: "" };
        """
}
