import { useCallback } from "react"
import {
  addEdge,
  Background,
  Controls,
  MiniMap,
  ReactFlow,
  useEdgesState,
  useNodesState
} from "@xyflow/react"
import "@xyflow/react/dist/style.css"
import { initialEdges, initialNodes } from "./initial-elements"
import AnnotationNode from "./nodes/annotation-node"
import ToolbarNode from "./nodes/toolbar-node"
import ResizerNode from "./nodes/resizer-node"
import CircleNode from "./nodes/circle-node"
import TextInputNode from "./nodes/text-input-node"
import ButtonEdge from "./edges/button-edge"

const nodeTypes = {
  annotation: AnnotationNode,
  tools: ToolbarNode,
  resizer: ResizerNode,
  circle: CircleNode,
  textinput: TextInputNode
}

const edgeTypes = {
  button: ButtonEdge
}

export default function Graph() {
  const [nodes, setNodes, onNodesChange] = useNodesState(initialNodes)
  const [edges, setEdges, onEdgesChange] = useEdgesState(initialEdges)

  const onConnect = useCallback((params) => setEdges((eds) => addEdge(params, eds)), [setEdges])

  const nodeClassName = useCallback((node) => node.type || "", [])

  return (
    <div className="h-full w-full">
      <ReactFlow
        fitView
        nodes={nodes}
        edges={edges}
        nodeTypes={nodeTypes}
        edgeTypes={edgeTypes}
        onNodesChange={onNodesChange}
        onEdgesChange={onEdgesChange}
        onConnect={onConnect}
        attributionPosition="top-right"
      >
        <MiniMap zoomable pannable nodeClassName={nodeClassName} />
        <Controls />
        <Background />
      </ReactFlow>
    </div>
  )
}
