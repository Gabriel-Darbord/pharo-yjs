Extension { #name : 'YType' }

{ #category : '*Yjs-Tools' }
YType >> inspectedYjsParts [
	"Answer what the inspector shows below me, with an index or a name for each."

	^ self asArray collectWithIndex: [ :each :index | index -> each ]
]

{ #category : '*Yjs-Tools' }
YType >> inspectionItems: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Items'>
	^ YInspectedNode treeOf: (YInspectedNode name: nil value: self) children to: aBuilder
]
