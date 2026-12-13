interface Props { status: string }

const STATUS_STYLES: Record<string, string> = {
  POSTED:    'bg-green-700 text-white',
  PAID:      'bg-green-700 text-white',
  ACTIVE:    'bg-blue-700 text-white',
  PENDING:   'bg-yellow-600 text-white',
  REVERSED:  'bg-red-700 text-white',
  REJECTED:  'bg-red-900 text-white',
  EXCEPTION: 'bg-orange-700 text-white',
  CLOSED:    'bg-gray-600 text-white',
  OPEN:      'bg-blue-800 text-white',
  NPA:       'bg-red-800 text-white',
  'SMA-0':   'bg-yellow-700 text-white',
  'SMA-1':   'bg-orange-700 text-white',
  'SMA-2':   'bg-orange-900 text-white',
  STD:       'bg-green-800 text-white',
};

export function StatusBadge({ status }: Props) {
  const cls = STATUS_STYLES[status] ?? 'bg-gray-700 text-gray-200';
  return (
    <span className={`inline-block text-xs px-2 py-0.5 rounded font-mono font-bold uppercase ${cls}`}>
      {status}
    </span>
  );
}
