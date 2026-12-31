import { supabase } from './supabaseClient.js';

export const escapeHtml = (value) =>
  String(value ?? '').replace(/[&<>"']/g, (c) =>
    ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);

export async function runDiagnosticAnalysis(deviceType, symptoms) {
  const { data, error } = await supabase.functions.invoke('diagnose', {
    body: { deviceType, symptoms },
  });

  if (!error && data?.causes) return { html: render(data), demo: false };

  // Keeps the app usable if the AI isn't connected or the free quota runs out
  console.warn('AI unavailable:', error);
  const note = '<p class="notice">Demo result. The live AI is not reachable, so this is a generic sample and not a diagnosis of your symptoms.</p>';
  return { html: note + render(sample(deviceType)), demo: true };
}

function render({ causes = [], checks = [], repair = [], parts = [] }) {
  const items = (arr) => arr.map((x) => `<li>${escapeHtml(x)}</li>`).join('');
  const bars = causes.map((c) => {
    const pct = Math.min(100, Math.max(0, Number(c.confidence) || 0));
    return `<div class="cause">
      <div><span>${escapeHtml(c.title)}</span><b>${pct}%</b></div>
      <i style="--pct:${pct}%"></i>
    </div>`;
  }).join('');

  return `<h4>Likely causes</h4>${bars}
    <h4>How to confirm</h4><ol>${items(checks)}</ol>
    <h4>Repair</h4><ol>${items(repair)}</ol>
    <h4>Tools and parts</h4><ul>${items(parts)}</ul>`;
}

function sample(deviceType) {
  const phone = deviceType === 'Smartphone';
  return {
    causes: [
      { title: 'Power delivery fault', confidence: 60 },
      { title: phone ? 'Degraded battery' : 'Faulty RAM or storage', confidence: 25 },
      { title: 'Software or firmware corruption', confidence: 15 },
    ],
    checks: ['Test with a known-good charger.', 'Inspect the port and board for damage or corrosion.', 'Boot into safe or recovery mode.'],
    repair: ['Back up data if the device boots.', 'Replace the confirmed faulty part.', 'Retest under load.'],
    parts: ['Multimeter', 'Precision screwdriver set', phone ? 'Replacement battery' : 'Spare RAM module'],
  };
}
