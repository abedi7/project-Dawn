export const MAX_BYTES = 10 * 1024 * 1024;
const TYPES = {
  'application/pdf': ['pdf'],
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document': ['docx'],
};
export function validateUpload({ name, type, size }) {
  const ext = String(name).split('.').pop().toLowerCase();
  if (!TYPES[type]?.includes(ext)) return { ok: false, error: 'Only PDF or DOCX files are allowed.' };
  if (size > MAX_BYTES) return { ok: false, error: 'File exceeds the 10 MB limit.' };
  if (size === 0) return { ok: false, error: 'File is empty.' };
  return { ok: true };
}
