export function copyText(text: string): Promise<void> {
  try {
    return navigator.clipboard.writeText(text);
  } catch (error) {
    return Promise.reject(error);
  }
}

/**
 * Returns the files on the clipboard, or an empty list if the clipboard also has plain text.
 *
 * Office apps add a picture of the text to the copied content. In that case, we want to paste the text and not the
 * picture.
 */
export function pastedFiles(data: DataTransfer | null): File[] {
  if (!data) return [];
  const text = data.getData("text/plain").trim();
  if (text) return [];
  return Array.from(data.files);
}
