Extension { #name : 'YXmlFragment' }

{ #category : '*Yjs-Judge' }
YXmlFragment >> encodeForJudge: anEncoder [

	^ anEncoder kind: 'fragment' value: (anEncoder visitArray: self)
]
