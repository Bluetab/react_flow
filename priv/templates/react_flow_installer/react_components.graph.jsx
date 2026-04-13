import { useMemo } from "react"
import { Background, Controls, MiniMap, ReactFlow } from "@xyflow/react"
import "@xyflow/react/dist/style.css"
import { initialEdges, initialNodes } from "./initial-elements"

export default function Graph() {
  const nodes = useMemo(() => initialNodes, [])
  const edges = useMemo(() => initialEdges, [])

  return (
    <div className="h-full w-full">
      <ReactFlow fitView nodes={nodes} edges={edges}>
        <MiniMap />
        <Controls />
        <Background />
      </ReactFlow>
    </div>
  )
}
