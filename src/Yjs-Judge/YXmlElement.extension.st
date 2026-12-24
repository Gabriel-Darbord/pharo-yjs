Extension { #name : 'YXmlElement' }

{ #category : '*Yjs-Judge' }
YXmlElement >> encodeForJudge: anEncoder [

	^ (anEncoder kind: 'element' name: nodeName value: (anEncoder visitArray: self))
		  at: 'a' put: (anEncoder encodeEntries: self attributes);
		  yourself
]
