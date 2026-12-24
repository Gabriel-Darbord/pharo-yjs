"
I let a node of an XML document find its neighbours.
"
Trait {
	#name : 'TYXmlNode',
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'accessing' }
TYXmlNode >> nextSibling [
	"Answer the node behind me, or nil."

	^ self item ifNotNil: [ :place | place nextVisible ifNotNil: [ :next | next content type ] ]
]

{ #category : 'accessing' }
TYXmlNode >> previousSibling [
	"Answer the node before me, or nil."

	^ self item ifNotNil: [ :place | place previousVisible ifNotNil: [ :previous | previous content type ] ]
]
