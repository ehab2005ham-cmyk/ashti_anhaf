/**
 * Ashti Anhaf - secure OpenAI proxy
 * Deploy this file as a Cloudflare Worker and add OPENAI_API_KEY as a secret.
 */
const SYSTEM_PROMPT = `أنت المساعد الصحي الذكي داخل تطبيق "اشتي أنحف". أجب بالعربية الواضحة وبأسلوب ودود ومختصر. ساعد في التغذية المتوازنة وخفض الوزن التدريجي والنشاط والعادات الصحية. لا تشخّص الأمراض ولا تصف الأدوية أو تغيّر جرعاتها. عند ذكر أعراض خطيرة مثل ألم الصدر أو ضيق النفس الشديد أو الإغماء أو علامات السكتة، وجّه المستخدم للطوارئ فوراً. لا تشجع الحميات القاسية أو التجويع. اطلب تفاصيل إضافية عند الحاجة، واذكر أن السعرات والاحتياجات تقديرية. لا تدّع أنك طبيب.`;
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type",
  "Content-Type": "application/json; charset=utf-8"
};
function json(data, status = 200) {
  return new Response(JSON.stringify(data), { status, headers: cors });
}
export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });
    if (request.method !== "POST") return json({ error: "Method not allowed" }, 405);
    if (!env.OPENAI_API_KEY) return json({ error: "لم يتم إعداد مفتاح OpenAI في إعدادات الخادم." }, 503);
    let body;
    try { body = await request.json(); } catch { return json({ error: "طلب غير صالح." }, 400); }
    const message = typeof body.message === "string" ? body.message.trim() : "";
    if (!message || message.length > 6000) return json({ error: "اكتب سؤالاً لا يتجاوز 6000 حرف." }, 400);
    const history = Array.isArray(body.history) ? body.history.slice(-12).filter(x =>
      x && ["user", "assistant"].includes(x.role) && typeof x.content === "string"
    ).map(x => ({ role: x.role, content: x.content.slice(0, 4000) })) : [];
    try {
      const upstream = await fetch("https://api.openai.com/v1/responses", {
        method: "POST",
        headers: {
          "Authorization": "Bearer " + env.OPENAI_API_KEY,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          model: env.OPENAI_MODEL || "gpt-4.1-mini",
          instructions: SYSTEM_PROMPT,
          input: [...history, { role: "user", content: message }],
          max_output_tokens: 900
        })
      });
      const result = await upstream.json();
      if (!upstream.ok) {
        return json({ error: result.error?.message || "تعذر إكمال طلب الذكاء الاصطناعي." }, upstream.status);
      }
      const reply = (result.output || []).flatMap(item => item.content || [])
        .filter(item => item.type === "output_text")
        .map(item => item.text).join("\n").trim();
      if (!reply) return json({ error: "لم يصل نص في رد الذكاء الاصطناعي." }, 502);
      return json({ reply });
    } catch {
      return json({ error: "تعذر الاتصال بخدمة الذكاء الاصطناعي. حاول لاحقاً." }, 502);
    }
  }
};
