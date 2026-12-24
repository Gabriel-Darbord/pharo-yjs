Extension { #name : 'String' }

{ #category : '*Yjs-Core' }
String >> acceptYjsVisitor: aVisitor [

	^ aVisitor visitString: self
]

{ #category : '*Yjs-Core' }
String >> asYjsTextContent [
	"Copy me, as the content changes when more text comes behind it."

	^ YContentString units: (YUtf16 unitsFrom: self) copy
]
