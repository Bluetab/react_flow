import { Handle, Position } from "@xyflow/react"

export default function TextInputNode({ data }) {
  return (
    <div className="w-56 rounded-lg border border-zinc-300 bg-white p-3 shadow-sm">
      <div className="mb-2 text-xs font-medium uppercase tracking-wide text-zinc-500">
        Editable node
      </div>
      <input
        className="w-full rounded border border-zinc-300 px-2 py-1 text-sm"
        defaultValue={data?.label || ""}
      />
      <Handle type="target" position={Position.Left} />
      <Handle type="source" position={Position.Right} />
    </div>
  )
}
