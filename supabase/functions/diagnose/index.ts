// Runs on Supabase, so the Gemini key never reaches the browser
const MODEL = Deno.env.get('GEMINI_MODEL') ?? 'gemini-3.5-flash-lite';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const list = { type: 'ARRAY', items: { type: 'STRING' } };
const schema = {
  type: 'OBJECT',
  properties: {
    causes: {
      type: 'ARRAY',
      items: {
        type: 'OBJECT',
        properties: { title: { type: 'STRING' }, confidence: { type: 'INTEGER' } },
        required: ['title', 'confidence'],
      },
    },
    checks: list,
    repair: list,
    parts: list,
  },
  required: ['causes', 'checks', 'repair', 'parts'],
};

const reply = (body: unknown, status = 200) =>
  Response.json(body, { status, headers: cors });

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });

  try {
    const key = Deno.env.get('GEMINI_API_KEY');
    if (!key) return reply({ error: 'GEMINI_API_KEY is not set' }, 500);

    const { deviceType, symptoms } = await req.json();
    if (!symptoms) return reply({ error: 'Symptoms are required' }, 400);

    const prompt = `You help electronics repair technicians.
Device: ${String(deviceType).slice(0, 50)}
Symptoms: ${String(symptoms).slice(0, 1500)}
Give 2-3 likely causes with confidence (0-100), checks to confirm, repair steps, and tools/parts. Keep each item to one or two sentences.`;

    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'x-goog-api-key': key },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: { responseMimeType: 'application/json', responseSchema: schema },
        }),
      },
    );

    const data = await res.json();
    if (!res.ok) return reply({ error: data.error?.message ?? 'Gemini request failed' }, res.status);

    return reply(JSON.parse(data.candidates[0].content.parts[0].text));
  } catch (err) {
    return reply({ error: (err as Error).message }, 500);
  }
});
