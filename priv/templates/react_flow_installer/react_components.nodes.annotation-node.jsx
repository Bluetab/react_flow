import { Handle, Position } from "@xyflow/react"

export default function AnnotationNode({ data }) {
  return (
    <div className="rounded-md border border-indigo-200 bg-indigo-50 px-3 py-2 text-xs font-medium text-indigo-900 shadow-sm">
      {data?.label || "Annotation"}
      <Handle type="source" position={Position.Right} />
    </div>
  )
}
