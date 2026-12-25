/** A release is available only when the build has an explicit HTTPS APK URL. */
export function releaseDownload(raw = '') {
  try {
    const url = new URL(raw.trim());
    return url.protocol === 'https:' && !url.username && !url.password ? url.href : '';
  } catch {
    return '';
  }
}
