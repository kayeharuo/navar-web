import { useEffect } from 'react';

export function SaveResultAlert({ result, onClose }) {
 useEffect(() => {
  // Let the preceding modal close before opening the native browser alert.
  const timer = window.setTimeout(() => {
   window.confirm([result.title, ...(result.items || [])].join('\n\n'));
   onClose();
  }, 0);
  return () => window.clearTimeout(timer);
 }, [result, onClose]);
 return null;
}
