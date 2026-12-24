"
I read the texts that a YTextColumnWriter wrote, as UTF-16 code units.
"
Class {
	#name : 'YTextColumnReader',
	#superclass : 'Object',
	#instVars : [
		'units',
		'sizes',
		'position'
	],
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'instance creation' }
YTextColumnReader class >> on: aReader [

	^ self new setReader: aReader
]

{ #category : 'reading' }
YTextColumnReader >> next [
	"Answer the units of the next text."

	| start |
	start := position + 1.
	position := position + sizes next.
	position > units size ifTrue: [ YDecodeError signal: 'The texts end too early' ].
	^ YUtf16 repairEndsOf: (units copyFrom: start to: position)
]

{ #category : 'initialization' }
YTextColumnReader >> setReader: aReader [

	units := aReader readUnits.
	sizes := YUintRunReader on: aReader.
	position := 0
]
